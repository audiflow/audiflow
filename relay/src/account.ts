import { DurableObject } from 'cloudflare:workers';

import type { Env } from './index';
import { creatorKey } from './limiter';
import {
  type ClientMessage,
  type DeviceInfo,
  DEVICE_WRAP_OFFSET,
  type ErrorCode,
  type RevokeRefusal,
  MAX_CATCH_UP_CHARS,
  MAX_MESSAGE_CHARS,
  MIN_PROTOCOL_VERSION,
  decodeBase64Url,
  encodeBase64Url,
  parseClientMessage,
  sealedKeyVersion,
} from './protocol';

/** What a socket is, kept across hibernation. */
interface Attachment {
  /** Where the connection comes from, to count its failed attempts. */
  source: string;
  deviceId?: string;
}

/** Failed resumes and creates per source and minute. */
const MAX_FAILED_OPENINGS_PER_MINUTE = 30;
/** Wrong sync keys per source and hour before enrolling is refused. */
const MAX_FAILED_ENROLLS_PER_HOUR = 10;
/** Frames read per page while catching a device up. */
const CATCH_UP_PAGE = 200;
/**
 * Frames stored past which `pushed` asks for a snapshot, as base64url
 * characters. Uploading one deletes the frames it covers.
 */
export const FRAME_COMPACT_CHARS = 4 * 1024 * 1024;
/**
 * Frames stored past which pushes are refused with `full` until a snapshot
 * covers them: bounds what one account holds, along with the snapshot's
 * own size limit, whether or not its devices compact.
 */
export const FRAME_LIMIT_CHARS = 16 * 1024 * 1024;
/** Devices an account may have at once; removing one frees its place. */
export const MAX_DEVICES = 16;
/**
 * How long an account may go without any device connecting before the
 * relay deletes it. A device back after that finds no account and sets
 * sync up again from its own data.
 */
export const IDLE_MS = 180 * 24 * 3_600_000;

/**
 * One account: orders, stores, and fans out sealed frames, and keeps the
 * latest compacted snapshot (plan P1). It reads routing fields and the clear
 * key version of sealed blobs only; every value it stores is ciphertext it
 * cannot open (plan S3).
 *
 * Sockets use the hibernation API, so an idle account costs nothing while
 * its devices stay connected.
 */
export class AccountRelay extends DurableObject<Env> {
  private readonly sql: SqlStorage;

  /**
   * Failed attempts by source. Only failures count, so a stranger who
   * knows the account id cannot lock its devices out; and the 256-bit
   * sync key makes guessing hopeless anyway, so the limits only bound
   * load. In memory only: a hibernated or evicted object starts counting
   * again, which bounds abuse per wake-up rather than exactly.
   */
  private readonly failedOpenings = new Map<string, number[]>();
  private readonly failedEnrolls = new Map<string, number[]>();

  constructor(ctx: DurableObjectState, env: Env) {
    super(ctx, env);
    this.sql = ctx.storage.sql;
    this.createSchema();
  }

  private createSchema(): void {
    this.sql.exec(`
      CREATE TABLE IF NOT EXISTS account (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        account_id TEXT NOT NULL,
        verifier TEXT NOT NULL,
        sync_wrap TEXT NOT NULL,
        head INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL
      );
      CREATE TABLE IF NOT EXISTS device (
        device_id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        platform TEXT NOT NULL,
        public_key TEXT NOT NULL,
        tag TEXT NOT NULL,
        token_hash TEXT NOT NULL,
        added_at INTEGER NOT NULL,
        revoked_at INTEGER
      );
      CREATE TABLE IF NOT EXISTS frame (
        seq INTEGER PRIMARY KEY,
        device_id TEXT NOT NULL,
        blob TEXT NOT NULL
      );
      CREATE TABLE IF NOT EXISTS device_wrap (
        device_id TEXT PRIMARY KEY,
        blob TEXT NOT NULL
      );
      CREATE TABLE IF NOT EXISTS snapshot (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        covers_seq INTEGER NOT NULL,
        blob TEXT NOT NULL
      );
      CREATE TABLE IF NOT EXISTS usage (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        frame_chars INTEGER NOT NULL,
        last_active INTEGER NOT NULL
      );
    `);
  }

  override async fetch(request: Request): Promise<Response> {
    if (request.headers.get('Upgrade') !== 'websocket') {
      return new Response('expected a websocket', { status: 426 });
    }
    const pair = new WebSocketPair();
    this.ctx.acceptWebSocket(pair[1]);
    const source = request.headers.get('CF-Connecting-IP') ?? 'unknown';
    pair[1].serializeAttachment({ source } satisfies Attachment);
    return new Response(null, { status: 101, webSocket: pair[0] });
  }

  override async webSocketMessage(
    ws: WebSocket,
    raw: string | ArrayBuffer,
  ): Promise<void> {
    if (typeof raw !== 'string' || MAX_MESSAGE_CHARS < raw.length) {
      return this.error(ws, 'invalid');
    }
    const message = parseClientMessage(raw);
    if (message === null) return this.error(ws, 'invalid');
    await this.handle(ws, message);
  }

  private async handle(ws: WebSocket, m: ClientMessage): Promise<void> {
    switch (m.type) {
      case 'create':
        return this.onCreate(ws, m);
      case 'enroll':
        return this.onEnroll(ws, m);
      case 'hello':
        return this.onHello(ws, m);
      case 'push':
        return this.onPush(ws, m.frames);
      case 'snapshot':
        return this.onSnapshot(ws, m.coversSeq, m.blob);
      case 'revoke':
        return this.onRevoke(ws, m);
    }
  }

  private async onCreate(
    ws: WebSocket,
    m: Extract<ClientMessage, { type: 'create' }>,
  ): Promise<void> {
    const source = this.source(ws);
    if (!this.withinBudget(this.failedOpenings, source, MINUTE, MAX_FAILED_OPENINGS_PER_MINUTE)) {
      return this.error(ws, 'rateLimited');
    }
    if (this.account() !== null) {
      recordFailure(this.failedOpenings, source);
      return this.error(ws, 'exists');
    }
    const limiter = this.env.CREATES.get(this.env.CREATES.idFromName(creatorKey(source)));
    if (!(await limiter.take())) return this.error(ws, 'rateLimited');
    // Another create of this account may have run while the limiter answered.
    if (this.account() !== null) return this.error(ws, 'exists');
    this.sql.exec(
      'INSERT INTO account (id, account_id, verifier, sync_wrap, created_at) VALUES (1, ?, ?, ?, ?)',
      m.accountId,
      m.authVerifier,
      m.syncWrap,
      Date.now(),
    );
    const token = await this.addDevice(m.device);
    this.admit(ws, m.device.deviceId, { cursor: 0, token });
  }

  private async onEnroll(
    ws: WebSocket,
    m: Extract<ClientMessage, { type: 'enroll' }>,
  ): Promise<void> {
    const source = this.source(ws);
    if (!this.withinBudget(this.failedEnrolls, source, HOUR, MAX_FAILED_ENROLLS_PER_HOUR)) {
      return this.error(ws, 'rateLimited');
    }
    const account = this.account();
    const verifier = await sha256(decodeBase64Url(m.authSecret));
    if (
      account === null ||
      account.account_id !== m.accountId ||
      !timingSafeEqual(verifier, decodeBase64Url(account.verifier))
    ) {
      recordFailure(this.failedEnrolls, source);
      return this.error(ws, 'unauthorized');
    }
    // A removed device may enroll again: the current sync key is what
    // revocation took from it, so whoever presents it is the user. Its old
    // token stays dead, since enrolling replaces the token hash.
    const existing = this.device(m.device.deviceId);
    const listed = existing !== null && existing.revoked_at === null;
    // A listed device enrolls again only with the key it registered (a
    // join retried before the token was stored). Any holder of the sync
    // key can make a valid tag, so a new key here would let one take the
    // slot unseen, and the next revocation would seal the new keys to it.
    if (listed && existing.public_key !== m.device.publicKey) {
      return this.error(ws, 'deviceTaken');
    }
    if (!listed && MAX_DEVICES <= this.listedDevices().length) {
      return this.error(ws, 'tooManyDevices');
    }
    const token = await this.addDevice(m.device);
    this.admit(ws, m.device.deviceId, { cursor: 0, token });
    // Connected devices list the devices only from their welcome, and
    // would not show this one until they reconnect.
    const update = JSON.stringify({ type: 'devices', devices: this.listedDevices() });
    for (const other of this.ctx.getWebSockets()) {
      if (other !== ws && this.authed(other) !== null) send(other, update);
    }
  }

  private async onHello(
    ws: WebSocket,
    m: Extract<ClientMessage, { type: 'hello' }>,
  ): Promise<void> {
    if (m.protocolVersion < MIN_PROTOCOL_VERSION) {
      return this.error(ws, 'tooOld');
    }
    const source = this.source(ws);
    if (!this.withinBudget(this.failedOpenings, source, MINUTE, MAX_FAILED_OPENINGS_PER_MINUTE)) {
      return this.error(ws, 'rateLimited');
    }
    const account = this.account();
    const device = this.device(m.deviceId);
    const presented = await sha256(decodeBase64Url(m.token));
    if (
      account === null ||
      account.account_id !== m.accountId ||
      device === null ||
      !timingSafeEqual(presented, decodeBase64Url(device.token_hash))
    ) {
      recordFailure(this.failedOpenings, source);
      return this.error(ws, 'unauthorized');
    }
    if (device.revoked_at !== null) return this.error(ws, 'revoked');
    this.admit(ws, m.deviceId, { cursor: m.cursor, token: null });
  }

  private onPush(
    ws: WebSocket,
    frames: { clientId: string; blob: string }[],
  ): void {
    const deviceId = this.authed(ws);
    if (deviceId === null) return this.error(ws, 'unauthorized');
    if (!frames.every((f) => this.isCurrentKey(f.blob))) {
      return this.error(ws, 'rekeyed');
    }
    const stored0 = this.frameChars();
    const incoming = frames.reduce((n, f) => n + f.blob.length, 0);
    if (FRAME_LIMIT_CHARS < stored0 + incoming) return this.error(ws, 'full');
    const acks: { clientId: string; seq: number }[] = [];
    const stored: { seq: number; deviceId: string; blob: string }[] = [];
    this.ctx.storage.transactionSync(() => {
      let head = this.head();
      for (const f of frames) {
        head += 1;
        this.sql.exec(
          'INSERT INTO frame (seq, device_id, blob) VALUES (?, ?, ?)',
          head,
          deviceId,
          f.blob,
        );
        acks.push({ clientId: f.clientId, seq: head });
        stored.push({ seq: head, deviceId, blob: f.blob });
      }
      this.sql.exec('UPDATE account SET head = ? WHERE id = 1', head);
      this.sql.exec('UPDATE usage SET frame_chars = ? WHERE id = 1', stored0 + incoming);
    });
    // Others first, then the ack: each socket sees frames in seq order.
    const fanout = JSON.stringify({ type: 'frames', frames: stored });
    for (const other of this.ctx.getWebSockets()) {
      if (other !== ws && this.authed(other) !== null) send(other, fanout);
    }
    // Asked again on every push until a snapshot lands, so one lost on a
    // dropped connection costs nothing.
    const compact = FRAME_COMPACT_CHARS < stored0 + incoming;
    send(ws, JSON.stringify({ type: 'pushed', acks, ...(compact ? { compact: true } : {}) }));
  }

  private onSnapshot(ws: WebSocket, coversSeq: number, blob: string): void {
    if (this.authed(ws) === null) return this.error(ws, 'unauthorized');
    if (this.head() < coversSeq) return this.error(ws, 'invalid');
    if (!this.isCurrentKey(blob)) return this.error(ws, 'rekeyed');
    this.ctx.storage.transactionSync(() => {
      const current = this.snapshot();
      // An older snapshot than the one held changes nothing.
      if (current !== null && coversSeq < current.covers_seq) return;
      this.sql.exec(
        'INSERT INTO snapshot (id, covers_seq, blob) VALUES (1, ?, ?) ON CONFLICT (id) DO UPDATE SET covers_seq = excluded.covers_seq, blob = excluded.blob',
        coversSeq,
        blob,
      );
      this.sql.exec('DELETE FROM frame WHERE seq <= ?', coversSeq);
      this.recountFrames();
    });
    send(ws, JSON.stringify({ type: 'stored', coversSeq }));
  }

  /**
   * Removes a device from the account (plan P2, P3). The sender rotated the
   * sync key and the data key: the new verifier locks out enrolling with
   * the old sync key, and each remaining device gets the new keys sealed
   * to its public key. The snapshot re-seals the whole state at the head
   * under the new data key, so after this nothing stored needs a retired
   * key, and a device catching up holds only the new one.
   *
   * The revoked device keeps its token hash but is marked revoked, so it
   * hears `revoked` rather than `unauthorized` and can say why. Every other
   * connected device is told `rekeyed` and dropped: it reconnects and finds
   * its device wrap in `welcome`.
   */
  private onRevoke(
    ws: WebSocket,
    m: Extract<ClientMessage, { type: 'revoke' }>,
  ): void {
    const sender = this.authed(ws);
    if (sender === null) return this.error(ws, 'unauthorized');
    // A revoked device's socket is detached before it closes; this guards
    // any other path that would leave one attached.
    if (this.device(sender)?.revoked_at !== null) return this.error(ws, 'revoked');
    const account = this.account()!;
    const current = sealedKeyVersion(account.sync_wrap);
    const next = sealedKeyVersion(m.newSyncWrap);
    // Malformed rather than stale: a client that gets these wrong has a
    // bug, and a retry would only repeat it.
    if (current === null || next === null || next <= current) {
      return this.error(ws, 'invalid');
    }
    const sealedUnderNext =
      sealedKeyVersion(m.snapshot.blob) === next &&
      [...m.deviceWraps.values()].every(
        (w) => sealedKeyVersion(w, DEVICE_WRAP_OFFSET) === next,
      );
    if (!sealedUnderNext) return this.error(ws, 'invalid');

    const target = this.device(m.deviceId);
    if (m.deviceId === sender || target === null || target.revoked_at !== null) {
      return this.refuseRevoke(ws, m.deviceId, 'unknownDevice');
    }
    const remaining = this.sql
      .exec<{ device_id: string }>(
        'SELECT device_id FROM device WHERE revoked_at IS NULL AND device_id != ?',
        m.deviceId,
      )
      .toArray()
      .map((d) => d.device_id);
    const covered = (byDevice: Map<string, string>) =>
      remaining.length === byDevice.size && remaining.every((id) => byDevice.has(id));
    if (!covered(m.deviceWraps) || !covered(m.deviceTags)) {
      // With the current list, so the sender can seal for it and retry.
      send(
        ws,
        JSON.stringify({
          type: 'revoked',
          deviceId: m.deviceId,
          refused: 'devicesChanged' satisfies RevokeRefusal,
          devices: this.listedDevices(),
        }),
      );
      return;
    }
    if (m.snapshot.coversSeq !== account.head) {
      return this.refuseRevoke(ws, m.deviceId, 'behind');
    }

    this.ctx.storage.transactionSync(() => {
      this.sql.exec(
        'UPDATE device SET revoked_at = ? WHERE device_id = ?',
        Date.now(),
        m.deviceId,
      );
      this.sql.exec(
        'UPDATE account SET verifier = ?, sync_wrap = ? WHERE id = 1',
        m.newAuthVerifier,
        m.newSyncWrap,
      );
      for (const [deviceId, tag] of m.deviceTags) {
        this.sql.exec('UPDATE device SET tag = ? WHERE device_id = ?', tag, deviceId);
      }
      // Wraps of an earlier revocation carry retired keys.
      this.sql.exec('DELETE FROM device_wrap');
      for (const [deviceId, blob] of m.deviceWraps) {
        this.sql.exec(
          'INSERT INTO device_wrap (device_id, blob) VALUES (?, ?)',
          deviceId,
          blob,
        );
      }
      this.sql.exec(
        'INSERT INTO snapshot (id, covers_seq, blob) VALUES (1, ?, ?) ON CONFLICT (id) DO UPDATE SET covers_seq = excluded.covers_seq, blob = excluded.blob',
        m.snapshot.coversSeq,
        m.snapshot.blob,
      );
      this.sql.exec('DELETE FROM frame WHERE seq <= ?', m.snapshot.coversSeq);
      this.recountFrames();
    });

    send(ws, JSON.stringify({ type: 'revoked', deviceId: m.deviceId }));
    for (const other of this.ctx.getWebSockets()) {
      if (other === ws) continue;
      const id = this.authed(other);
      if (id === null) continue;
      this.error(other, id === m.deviceId ? 'revoked' : 'rekeyed');
      // Detached first: a closing socket may still deliver messages, and
      // none of them may act as the device any more.
      other.serializeAttachment({ source: this.source(other) } satisfies Attachment);
      close(other);
    }
  }

  private refuseRevoke(ws: WebSocket, deviceId: string, refused: RevokeRefusal): void {
    send(ws, JSON.stringify({ type: 'revoked', deviceId, refused }));
  }

  /** Whether [blob] is sealed under the account's current data key. */
  private isCurrentKey(blob: string): boolean {
    const account = this.account();
    if (account === null) return false;
    return sealedKeyVersion(blob) === sealedKeyVersion(account.sync_wrap);
  }

  /**
   * Sends `welcome`, then the catch-up `frames` (possibly empty): after the
   * snapshot when one goes along, else after the cursor. An enrolling
   * device gets the snapshot even at cursor 0, since it has merged nothing.
   */
  private admit(
    ws: WebSocket,
    deviceId: string,
    opts: { cursor: number; token: string | null },
  ): void {
    ws.serializeAttachment({ source: this.source(ws), deviceId } satisfies Attachment);
    this.touch();
    const account = this.account()!;
    const snapshot = this.snapshot();
    const sendSnapshot =
      snapshot !== null && (opts.token !== null || opts.cursor < snapshot.covers_seq);
    const devices = this.listedDevices();
    const deviceWrap = this.sql
      .exec<{ blob: string }>('SELECT blob FROM device_wrap WHERE device_id = ?', deviceId)
      .toArray()[0]?.blob;
    send(
      ws,
      JSON.stringify({
        type: 'welcome',
        minProtocolVersion: MIN_PROTOCOL_VERSION,
        ...(opts.token === null ? {} : { token: opts.token }),
        syncWrap: account.sync_wrap,
        // Left by a revocation; a device already holding its keys ignores it.
        ...(deviceWrap === undefined ? {} : { deviceWrap }),
        ...(sendSnapshot
          ? { snapshot: { coversSeq: snapshot.covers_seq, blob: snapshot.blob } }
          : {}),
        devices,
      }),
    );
    this.sendCatchUp(ws, sendSnapshot ? snapshot.covers_seq : opts.cursor);
  }

  /**
   * Sends every frame after [after] in seq order, paged from storage and
   * split into messages of at most [MAX_CATCH_UP_CHARS], so a long backlog
   * never sits in memory whole. Always sends at least one (possibly empty)
   * message; all but the last carry `more: true`. Storage calls are synchronous, so no push interleaves.
   */
  private sendCatchUp(ws: WebSocket, after: number): void {
    let batch: { seq: number; deviceId: string; blob: string }[] = [];
    let chars = 0;
    let sent = false;
    // Every message but the last says more follows, so a device knows
    // when it has caught up.
    const flush = (more: boolean) => {
      send(ws, JSON.stringify({ type: 'frames', frames: batch, ...(more ? { more: true } : {}) }));
      batch = [];
      chars = 0;
      sent = true;
    };
    let cursor = after;
    for (;;) {
      const page = this.sql
        .exec<{ seq: number; device_id: string; blob: string }>(
          'SELECT seq, device_id, blob FROM frame WHERE ? < seq ORDER BY seq LIMIT ?',
          cursor,
          CATCH_UP_PAGE,
        )
        .toArray();
      for (const f of page) {
        const size = f.blob.length + 64;
        if (batch.length !== 0 && MAX_CATCH_UP_CHARS < chars + size) flush(true);
        batch.push({ seq: f.seq, deviceId: f.device_id, blob: f.blob });
        chars += size;
        cursor = f.seq;
      }
      if (page.length < CATCH_UP_PAGE) break;
    }
    if (batch.length !== 0 || !sent) flush(false);
  }

  /** The devices `welcome` lists: every one not revoked. */
  private listedDevices(): DeviceInfo[] {
    return this.sql
      .exec<{ device_id: string; name: string; platform: string; public_key: string; tag: string }>(
        'SELECT device_id, name, platform, public_key, tag FROM device WHERE revoked_at IS NULL ORDER BY added_at',
      )
      .toArray()
      .map((d) => ({
        deviceId: d.device_id,
        name: d.name,
        platform: d.platform,
        publicKey: d.public_key,
        tag: d.tag,
      }));
  }

  /** Registers or re-enrolls [device] and returns its new token. */
  private async addDevice(device: DeviceInfo): Promise<string> {
    const token = encodeBase64Url(crypto.getRandomValues(new Uint8Array(32)));
    const hash = encodeBase64Url(await sha256(decodeBase64Url(token)));
    this.sql.exec(
      'INSERT INTO device (device_id, name, platform, public_key, tag, token_hash, added_at) VALUES (?, ?, ?, ?, ?, ?, ?) ON CONFLICT (device_id) DO UPDATE SET name = excluded.name, platform = excluded.platform, public_key = excluded.public_key, tag = excluded.tag, token_hash = excluded.token_hash, revoked_at = NULL',
      device.deviceId,
      device.name,
      device.platform,
      device.publicKey,
      device.tag,
      hash,
      Date.now(),
    );
    return token;
  }

  private authed(ws: WebSocket): string | null {
    const a = ws.deserializeAttachment() as Attachment | null;
    return a?.deviceId ?? null;
  }

  private error(ws: WebSocket, code: ErrorCode): void {
    send(ws, JSON.stringify({ type: 'error', code }));
  }

  private source(ws: WebSocket): string {
    const a = ws.deserializeAttachment() as Attachment | null;
    return a?.source ?? 'unknown';
  }

  /** Whether [source] has failures left in the window; prunes old ones. */
  private withinBudget(
    failures: Map<string, number[]>,
    source: string,
    windowMs: number,
    max: number,
  ): boolean {
    const times = failures.get(source);
    if (times === undefined) return true;
    prune(times, windowMs);
    if (times.length === 0) {
      failures.delete(source);
      return true;
    }
    return times.length < max;
  }

  private account() {
    return (
      this.sql
        .exec<{ account_id: string; verifier: string; sync_wrap: string; head: number }>(
          'SELECT account_id, verifier, sync_wrap, head FROM account WHERE id = 1',
        )
        .toArray()[0] ?? null
    );
  }

  private device(deviceId: string) {
    return (
      this.sql
        .exec<{ token_hash: string; public_key: string; revoked_at: number | null }>(
          'SELECT token_hash, public_key, revoked_at FROM device WHERE device_id = ?',
          deviceId,
        )
        .toArray()[0] ?? null
    );
  }

  private snapshot() {
    return (
      this.sql
        .exec<{ covers_seq: number; blob: string }>(
          'SELECT covers_seq, blob FROM snapshot WHERE id = 1',
        )
        .toArray()[0] ?? null
    );
  }

  /** Frames stored, as base64url characters. */
  private frameChars(): number {
    const row = this.sql
      .exec<{ frame_chars: number }>('SELECT frame_chars FROM usage WHERE id = 1')
      .toArray()[0];
    if (row !== undefined) return row.frame_chars;
    this.touch();
    return this.frameChars();
  }

  private recountFrames(): void {
    this.sql.exec(
      'UPDATE usage SET frame_chars = (SELECT COALESCE(SUM(length(blob)), 0) FROM frame) WHERE id = 1',
    );
  }

  /**
   * Records that a device connected, and moves the idle check to [IDLE_MS]
   * from now. The alarm write is not awaited: the output gate holds every
   * reply until it is stored.
   */
  private touch(now = Date.now()): void {
    this.sql.exec(
      'INSERT INTO usage (id, frame_chars, last_active) VALUES (1, (SELECT COALESCE(SUM(length(blob)), 0) FROM frame), ?) ON CONFLICT (id) DO UPDATE SET last_active = excluded.last_active',
      now,
    );
    void this.ctx.storage.setAlarm(now + IDLE_MS);
  }

  /**
   * Deletes the account once no device has connected for [IDLE_MS]. A
   * device connected all along counts as active: it was admitted before
   * and still holds its socket.
   */
  override async alarm(): Promise<void> {
    const now = Date.now();
    if (this.ctx.getWebSockets().some((ws) => this.authed(ws) !== null)) {
      return this.touch(now);
    }
    const lastActive = this.sql
      .exec<{ last_active: number }>('SELECT last_active FROM usage WHERE id = 1')
      .toArray()[0]?.last_active;
    if (lastActive !== undefined && now < lastActive + IDLE_MS) {
      await this.ctx.storage.setAlarm(lastActive + IDLE_MS);
      return;
    }
    for (const ws of this.ctx.getWebSockets()) close(ws);
    await this.ctx.storage.deleteAlarm();
    await this.ctx.storage.deleteAll();
    // This instance may serve a new create of the same account id.
    this.createSchema();
  }

  private head(): number {
    return this.account()?.head ?? 0;
  }
}

function send(ws: WebSocket, text: string): void {
  try {
    ws.send(text);
  } catch {
    // A socket closing under us; its device catches up on reconnect.
  }
}

function close(ws: WebSocket): void {
  try {
    ws.close(1000, 'closed by the relay');
  } catch {
    // Already closing.
  }
}

async function sha256(bytes: Uint8Array): Promise<Uint8Array> {
  return new Uint8Array(await crypto.subtle.digest('SHA-256', bytes));
}

function timingSafeEqual(a: Uint8Array, b: Uint8Array): boolean {
  if (a.length !== b.length) return false;
  return crypto.subtle.timingSafeEqual(a, b);
}

function prune(times: number[], windowMs: number): void {
  const cutoff = Date.now() - windowMs;
  while (times.length !== 0 && times[0]! < cutoff) times.shift();
}

function recordFailure(failures: Map<string, number[]>, source: string): void {
  const times = failures.get(source);
  if (times === undefined) failures.set(source, [Date.now()]);
  else times.push(Date.now());
}

const MINUTE = 60_000;
const HOUR = 3_600_000;
