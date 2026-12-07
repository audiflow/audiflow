import { SELF, env, runDurableObjectAlarm, runInDurableObject } from 'cloudflare:test';
import { describe, expect, it } from 'vitest';

import { FRAME_COMPACT_CHARS, FRAME_LIMIT_CHARS, IDLE_MS, MAX_DEVICES } from '../src/account';
import type { Env } from '../src/index';
import { MAX_CREATES_PER_HOUR, creatorKey } from '../src/limiter';
import { encodeBase64Url } from '../src/protocol';

const bindings = env as unknown as Env;

/**
 * A source of its own per account the helpers create: storage outlives a
 * test, so one shared source would reach the create limit.
 */
let creators = 0;
function newCreator(): string {
  creators += 1;
  return `2001:db8:${creators.toString(16)}::1`;
}

type Message = Record<string, unknown> & { type: string };

/** One device's socket with a queue of what the relay sent it. */
class Client {
  private readonly queue: Message[] = [];
  private readonly waiters: ((m: Message) => void)[] = [];
  /** Device-list updates, kept apart: most tests are about the rest. */
  readonly deviceUpdates: Message[] = [];

  private constructor(private readonly ws: WebSocket) {
    ws.addEventListener('message', (e) => {
      const m = JSON.parse(e.data as string) as Message;
      if (m.type === 'devices') {
        this.deviceUpdates.push(m);
        return;
      }
      const waiter = this.waiters.shift();
      if (waiter) waiter(m);
      else this.queue.push(m);
    });
  }

  static async open(account: string, source = '192.0.2.1'): Promise<Client> {
    const res = await SELF.fetch(`https://relay.test/v1/connect?account=${account}`, {
      headers: { Upgrade: 'websocket', 'CF-Connecting-IP': source },
    });
    expect(res.status).toBe(101);
    const ws = res.webSocket!;
    ws.accept();
    return new Client(ws);
  }

  send(m: unknown): void {
    this.ws.send(typeof m === 'string' ? m : JSON.stringify(m));
  }

  next(): Promise<Message> {
    const m = this.queue.shift();
    if (m) return Promise.resolve(m);
    return new Promise((resolve) => this.waiters.push(resolve));
  }

  close(): void {
    this.ws.close();
  }
}

function randomBytes(n: number): Uint8Array {
  return crypto.getRandomValues(new Uint8Array(n));
}

/**
 * Bytes laid out as a client seals them: algId, keyVersion (big endian),
 * then [body]; the relay reads only the header. [prefix] bytes lead, as
 * the ephemeral public key of a device wrap does.
 */
function sealed(body: string, version = 1, prefix = 0): string {
  const text = new TextEncoder().encode(body);
  const out = new Uint8Array(prefix + 5 + text.length);
  out.set(randomBytes(prefix), 0);
  out[prefix] = 1;
  new DataView(out.buffer).setUint32(prefix + 1, version);
  out.set(text, prefix + 5);
  return encodeBase64Url(out);
}

async function sha256(bytes: Uint8Array): Promise<Uint8Array> {
  return new Uint8Array(await crypto.subtle.digest('SHA-256', bytes));
}

/** Each device id keeps one key pair, as an install does. */
const publicKeys = new Map<string, string>();

function device(id: string, publicKey?: string) {
  if (!publicKeys.has(id)) publicKeys.set(id, encodeBase64Url(randomBytes(32)));
  return {
    deviceId: id,
    name: id,
    platform: 'ios',
    publicKey: publicKey ?? publicKeys.get(id)!,
    tag: encodeBase64Url(randomBytes(32)),
  };
}

async function newAccount() {
  const accountId = encodeBase64Url(randomBytes(16));
  const authSecret = randomBytes(32);
  return {
    accountId,
    authSecret: encodeBase64Url(authSecret),
    authVerifier: encodeBase64Url(await sha256(authSecret)),
    syncWrap: sealed('wrap'),
  };
}

/** Creates an account from device A and returns its socket and token. */
async function create(acct: Awaited<ReturnType<typeof newAccount>>) {
  const a = await Client.open(acct.accountId, newCreator());
  a.send({
    type: 'create',
    protocolVersion: 1,
    accountId: acct.accountId,
    authVerifier: acct.authVerifier,
    syncWrap: acct.syncWrap,
    device: device('A'),
  });
  const welcome = await a.next();
  expect(welcome.type).toBe('welcome');
  expect(await a.next()).toEqual({ type: 'frames', frames: [] });
  return { a, token: welcome.token as string };
}

async function enroll(acct: Awaited<ReturnType<typeof newAccount>>, id: string) {
  const c = await Client.open(acct.accountId);
  c.send({
    type: 'enroll',
    protocolVersion: 1,
    accountId: acct.accountId,
    authSecret: acct.authSecret,
    device: device(id),
  });
  const welcome = await c.next();
  const frames = await c.next();
  return { c, welcome, frames };
}

const A1 = sealed('frame A');
const B1 = sealed('frame B');
const SNAP = sealed('snapshot');

describe('relay', () => {
  it('creates an account and issues a token', async () => {
    const acct = await newAccount();
    const { token } = await create(acct);
    expect(token).toMatch(/^[A-Za-z0-9_-]{43}$/);
  });

  it('refuses to create an account twice', async () => {
    const acct = await newAccount();
    await create(acct);
    const again = await Client.open(acct.accountId);
    again.send({
      type: 'create',
      protocolVersion: 1,
      accountId: acct.accountId,
      authVerifier: acct.authVerifier,
      syncWrap: acct.syncWrap,
      device: device('X'),
    });
    expect(await again.next()).toEqual({ type: 'error', code: 'exists' });
  });

  it('enrolls with the sync key and hands out the wrap and devices', async () => {
    const acct = await newAccount();
    await create(acct);
    const { welcome } = await enroll(acct, 'B');
    expect(welcome.type).toBe('welcome');
    expect(welcome.syncWrap).toBe(acct.syncWrap);
    expect((welcome.devices as { deviceId: string }[]).map((d) => d.deviceId)).toEqual([
      'A',
      'B',
    ]);
  });

  it('refuses a wrong sync key, and stops trying after too many', async () => {
    const acct = await newAccount();
    await create(acct);
    const c = await Client.open(acct.accountId);
    const attempt = () =>
      c.send({
        type: 'enroll',
        protocolVersion: 1,
        accountId: acct.accountId,
        authSecret: encodeBase64Url(randomBytes(32)),
        device: device('M'),
      });
    for (let i = 0; i < 10; i++) {
      attempt();
      expect(await c.next()).toEqual({ type: 'error', code: 'unauthorized' });
    }
    attempt();
    expect(await c.next()).toEqual({ type: 'error', code: 'rateLimited' });
  });

  it('resumes with the token and refuses a forged one', async () => {
    const acct = await newAccount();
    const { token } = await create(acct);
    const ok = await Client.open(acct.accountId);
    ok.send({ type: 'hello', protocolVersion: 1, accountId: acct.accountId, deviceId: 'A', token, cursor: 0 });
    expect((await ok.next()).type).toBe('welcome');

    const forged = await Client.open(acct.accountId);
    forged.send({
      type: 'hello',
      protocolVersion: 1,
      accountId: acct.accountId,
      deviceId: 'A',
      token: encodeBase64Url(randomBytes(32)),
      cursor: 0,
    });
    expect(await forged.next()).toEqual({ type: 'error', code: 'unauthorized' });
  });

  it('tells the connected devices when one enrolls', async () => {
    const acct = await newAccount();
    const { a } = await create(acct);
    const { c: b } = await enroll(acct, 'B');
    // Wait on a later message: the update is sent before it.
    b.send({ type: 'push', frames: [{ clientId: 'c1', blob: B1 }] });
    await a.next();

    expect(a.deviceUpdates).toHaveLength(1);
    const devices = a.deviceUpdates[0]!.devices as { deviceId: string }[];
    expect(devices.map((d) => d.deviceId)).toEqual(['A', 'B']);
    // The enrolling device has them in its welcome.
    expect(b.deviceUpdates).toHaveLength(0);
  });

  it('orders frames, fans them out, and acknowledges them', async () => {
    const acct = await newAccount();
    const { a } = await create(acct);
    const { c: b } = await enroll(acct, 'B');

    a.send({ type: 'push', frames: [{ clientId: 'c1', blob: A1 }, { clientId: 'c2', blob: B1 }] });

    expect(await b.next()).toEqual({
      type: 'frames',
      frames: [
        { seq: 1, deviceId: 'A', blob: A1 },
        { seq: 2, deviceId: 'A', blob: B1 },
      ],
    });
    expect(await a.next()).toEqual({
      type: 'pushed',
      acks: [
        { clientId: 'c1', seq: 1 },
        { clientId: 'c2', seq: 2 },
      ],
    });
  });

  it('rejects presence, which the protocol no longer has', async () => {
    const acct = await newAccount();
    const { a } = await create(acct);

    a.send({ type: 'presence', blob: sealed('presence') });

    expect(await a.next()).toEqual({ type: 'error', code: 'invalid' });
  });

  it('catches a device up from its cursor', async () => {
    const acct = await newAccount();
    const { a, token } = await create(acct);
    a.send({ type: 'push', frames: [{ clientId: 'c1', blob: A1 }, { clientId: 'c2', blob: B1 }] });
    await a.next();

    const again = await Client.open(acct.accountId);
    again.send({ type: 'hello', protocolVersion: 1, accountId: acct.accountId, deviceId: 'A', token, cursor: 1 });
    await again.next();
    expect(await again.next()).toEqual({
      type: 'frames',
      frames: [{ seq: 2, deviceId: 'A', blob: B1 }],
    });
  });

  it('keeps a snapshot in place of the frames it covers', async () => {
    const acct = await newAccount();
    const { a } = await create(acct);
    a.send({ type: 'push', frames: [{ clientId: 'c1', blob: A1 }, { clientId: 'c2', blob: B1 }] });
    await a.next();

    a.send({ type: 'snapshot', coversSeq: 1, blob: SNAP });
    expect(await a.next()).toEqual({ type: 'stored', coversSeq: 1 });

    const { welcome, frames } = await enroll(acct, 'B');
    expect(welcome.snapshot).toEqual({ coversSeq: 1, blob: SNAP });
    expect(frames).toEqual({ type: 'frames', frames: [{ seq: 2, deviceId: 'A', blob: B1 }] });
  });

  it('refuses a snapshot ahead of the frames it claims to cover', async () => {
    const acct = await newAccount();
    const { a } = await create(acct);
    a.send({ type: 'snapshot', coversSeq: 5, blob: SNAP });
    expect(await a.next()).toEqual({ type: 'error', code: 'invalid' });
  });

  it('refuses pushes before a session opens', async () => {
    const acct = await newAccount();
    await create(acct);
    const stranger = await Client.open(acct.accountId);
    stranger.send({ type: 'push', frames: [{ clientId: 'c1', blob: A1 }] });
    expect(await stranger.next()).toEqual({ type: 'error', code: 'unauthorized' });
  });

  it('rejects malformed messages', async () => {
    const acct = await newAccount();
    const c = await Client.open(acct.accountId);
    c.send('not json');
    expect(await c.next()).toEqual({ type: 'error', code: 'invalid' });
    c.send({ type: 'push', frames: 'nope' });
    expect(await c.next()).toEqual({ type: 'error', code: 'invalid' });
  });

  it('rejects a connection without a valid account id', async () => {
    const res = await SELF.fetch('https://relay.test/v1/connect?account=short', {
      headers: { Upgrade: 'websocket' },
    });
    expect(res.status).toBe(400);
  });

  it("a stranger's failures do not lock out the account's devices", async () => {
    const acct = await newAccount();
    const { token } = await create(acct);
    const stranger = await Client.open(acct.accountId, '198.51.100.7');
    for (let i = 0; i < 10; i++) {
      stranger.send({
        type: 'enroll',
        protocolVersion: 1,
        accountId: acct.accountId,
        authSecret: encodeBase64Url(randomBytes(32)),
        device: device('M'),
      });
      await stranger.next();
    }
    for (let i = 0; i < 30; i++) {
      stranger.send({
        type: 'hello',
        protocolVersion: 1,
        accountId: acct.accountId,
        deviceId: 'A',
        token: encodeBase64Url(randomBytes(32)),
        cursor: 0,
      });
      await stranger.next();
    }

    const { welcome } = await enroll(acct, 'B');
    expect(welcome.type).toBe('welcome');
    const a = await Client.open(acct.accountId);
    a.send({ type: 'hello', protocolVersion: 1, accountId: acct.accountId, deviceId: 'A', token, cursor: 0 });
    expect((await a.next()).type).toBe('welcome');
  });

  it('rejects credentials of the wrong length', async () => {
    const acct = await newAccount();
    await create(acct);
    const c = await Client.open(acct.accountId);
    c.send({ type: 'enroll', protocolVersion: 1, accountId: acct.accountId, authSecret: 'A', device: device('M') });
    expect(await c.next()).toEqual({ type: 'error', code: 'invalid' });
    c.send({ type: 'hello', protocolVersion: 1, accountId: acct.accountId, deviceId: 'A', token: 'AAAA', cursor: 0 });
    expect(await c.next()).toEqual({ type: 'error', code: 'invalid' });
  });

  it('splits a long catch-up into several messages in seq order', async () => {
    const acct = await newAccount();
    const { a } = await create(acct);
    // 12 frames of ~0.9 MB: more than one 4 MB message.
    const blob = sealed('A'.repeat(675_000));
    for (let i = 0; i < 3; i++) {
      a.send({
        type: 'push',
        frames: Array.from({ length: 4 }, (_, j) => ({ clientId: `c${i}-${j}`, blob })),
      });
      await a.next();
    }

    const { c, welcome, frames } = await enroll(acct, 'B');
    expect(welcome.type).toBe('welcome');
    const seqs: number[] = [];
    let messages = 0;
    let m = frames;
    for (;;) {
      expect(m.type).toBe('frames');
      messages++;
      seqs.push(...(m.frames as { seq: number }[]).map((f) => f.seq));
      if (seqs.length === 12) {
        expect(m.more).toBeUndefined();
        break;
      }
      expect(m.more).toBe(true);
      m = await c.next();
    }
    expect(1 < messages).toBe(true);
    expect(seqs).toEqual(Array.from({ length: 12 }, (_, i) => i + 1));
  });

  describe('revoke', () => {
    /** A creates, B and C enroll; returns their sockets and tokens. */
    async function threeDevices() {
      const acct = await newAccount();
      const { a } = await create(acct);
      const b = await enroll(acct, 'B');
      const c = await enroll(acct, 'C');
      return { acct, a, b: b.c, bToken: b.welcome.token as string, c: c.c, cToken: c.welcome.token as string };
    }

    async function rotated() {
      const secret = randomBytes(32);
      return {
        authSecret: encodeBase64Url(secret),
        newAuthVerifier: encodeBase64Url(await sha256(secret)),
        newSyncWrap: sealed('wrap 2', 2),
      };
    }

    function revokeMessage(
      keys: Awaited<ReturnType<typeof rotated>>,
      target: string,
      wrapsFor: string[],
      opts: { coversSeq?: number; version?: number } = {},
    ) {
      const version = opts.version ?? 2;
      return {
        type: 'revoke',
        deviceId: target,
        newAuthVerifier: keys.newAuthVerifier,
        newSyncWrap: keys.newSyncWrap,
        deviceWraps: Object.fromEntries(wrapsFor.map((id) => [id, sealed(`keys for ${id}`, version, 32)])),
        deviceTags: Object.fromEntries(wrapsFor.map((id) => [id, encodeBase64Url(randomBytes(32))])),
        snapshot: { coversSeq: opts.coversSeq ?? 0, blob: sealed('state', version) },
      };
    }

    it('drops the device, re-keys the others, and locks out the old sync key', async () => {
      const { acct, a, b, bToken, c, cToken } = await threeDevices();
      a.send({ type: 'push', frames: [{ clientId: 'c1', blob: A1 }] });
      expect((await a.next()).type).toBe('pushed');
      expect((await b.next()).type).toBe('frames');
      expect((await c.next()).type).toBe('frames');
      const keys = await rotated();
      const message = revokeMessage(keys, 'C', ['A', 'B'], { coversSeq: 1 });
      a.send(message);

      expect(await a.next()).toEqual({ type: 'revoked', deviceId: 'C' });
      expect(await c.next()).toEqual({ type: 'error', code: 'revoked' });
      expect(await b.next()).toEqual({ type: 'error', code: 'rekeyed' });

      // The revoked device hears why on resuming.
      const c2 = await Client.open(acct.accountId);
      c2.send({ type: 'hello', protocolVersion: 1, accountId: acct.accountId, deviceId: 'C', token: cToken, cursor: 0 });
      expect(await c2.next()).toEqual({ type: 'error', code: 'revoked' });
      // Enrolling again with the old sync key is refused like anyone's.
      const c3 = await Client.open(acct.accountId);
      c3.send({ type: 'enroll', protocolVersion: 1, accountId: acct.accountId, authSecret: acct.authSecret, device: device('C') });
      expect(await c3.next()).toEqual({ type: 'error', code: 'unauthorized' });

      // The old sync key no longer enrolls anyone.
      const stranger = await Client.open(acct.accountId, '192.0.2.9');
      stranger.send({ type: 'enroll', protocolVersion: 1, accountId: acct.accountId, authSecret: acct.authSecret, device: device('D') });
      expect(await stranger.next()).toEqual({ type: 'error', code: 'unauthorized' });

      // A remaining device finds its wrap and the re-sealed state.
      const b2 = await Client.open(acct.accountId);
      b2.send({ type: 'hello', protocolVersion: 1, accountId: acct.accountId, deviceId: 'B', token: bToken, cursor: 0 });
      const welcome = await b2.next();
      expect(welcome.deviceWrap).toBe(message.deviceWraps.B);
      expect(welcome.syncWrap).toBe(keys.newSyncWrap);
      // B was behind the snapshot: it gets the state, and no retired frame.
      expect(welcome.snapshot).toEqual(message.snapshot);
      expect(await b2.next()).toEqual({ type: 'frames', frames: [] });
      const listed = welcome.devices as { deviceId: string; tag: string }[];
      expect(listed.map((d) => d.deviceId)).toEqual(['A', 'B']);
      // Tagged under the new sync key now.
      expect(listed.map((d) => d.tag)).toEqual([message.deviceTags.A, message.deviceTags.B]);

      // The new sync key enrolls a new device.
      const d = await Client.open(acct.accountId);
      d.send({ type: 'enroll', protocolVersion: 1, accountId: acct.accountId, authSecret: keys.authSecret, device: device('D') });
      const dWelcome = await d.next();
      expect(dWelcome.type).toBe('welcome');
      expect(dWelcome.deviceWrap).toBeUndefined();
    });

    it('lets a removed device rejoin with the new sync key', async () => {
      const { acct, a, b, c, cToken } = await threeDevices();
      const keys = await rotated();
      a.send(revokeMessage(keys, 'C', ['A', 'B']));
      expect((await a.next()).type).toBe('revoked');
      expect((await b.next()).type).toBe('error');
      expect((await c.next()).type).toBe('error');

      // Whoever holds the new code is the user, so the same device joins
      // again as a new enrollment.
      const c2 = await Client.open(acct.accountId);
      c2.send({ type: 'enroll', protocolVersion: 1, accountId: acct.accountId, authSecret: keys.authSecret, device: device('C') });
      const welcome = await c2.next();
      expect(welcome.type).toBe('welcome');
      expect(welcome.deviceWrap).toBeUndefined();
      expect((welcome.devices as { deviceId: string }[]).map((d) => d.deviceId)).toEqual(['A', 'B', 'C']);
      expect(await c2.next()).toEqual({ type: 'frames', frames: [] });

      // The token from before the removal stays dead; the new one works.
      const old = await Client.open(acct.accountId);
      old.send({ type: 'hello', protocolVersion: 1, accountId: acct.accountId, deviceId: 'C', token: cToken, cursor: 0 });
      expect(await old.next()).toEqual({ type: 'error', code: 'unauthorized' });
      const resumed = await Client.open(acct.accountId);
      resumed.send({ type: 'hello', protocolVersion: 1, accountId: acct.accountId, deviceId: 'C', token: welcome.token, cursor: 0 });
      expect((await resumed.next()).type).toBe('welcome');

      // A later removal of it works as for any device.
      const keys3 = { ...(await rotated()), newSyncWrap: sealed('wrap 3', 3) };
      a.send(revokeMessage(keys3, 'C', ['A', 'B'], { version: 3 }));
      expect(await a.next()).toEqual({ type: 'revoked', deviceId: 'C' });
    });

    it('refuses what a retired data key sealed', async () => {
      const { a } = await threeDevices();
      a.send(revokeMessage(await rotated(), 'C', ['A', 'B']));
      expect((await a.next()).type).toBe('revoked');

      a.send({ type: 'push', frames: [{ clientId: 'c1', blob: A1 }] });
      expect(await a.next()).toEqual({ type: 'error', code: 'rekeyed' });
      a.send({ type: 'snapshot', coversSeq: 0, blob: SNAP });
      expect(await a.next()).toEqual({ type: 'error', code: 'rekeyed' });

      a.send({ type: 'push', frames: [{ clientId: 'c2', blob: sealed('new', 2) }] });
      expect((await a.next()).type).toBe('pushed');
    });

    it('refuses a snapshot that does not cover the head', async () => {
      const { a, b } = await threeDevices();
      a.send({ type: 'push', frames: [{ clientId: 'c1', blob: A1 }] });
      expect((await a.next()).type).toBe('pushed');
      a.send(revokeMessage(await rotated(), 'C', ['A', 'B'], { coversSeq: 0 }));
      expect(await a.next()).toEqual({ type: 'revoked', deviceId: 'C', refused: 'behind' });
      // Nothing changed: B still pushes under the current key.
      expect((await b.next()).type).toBe('frames');
      b.send({ type: 'push', frames: [{ clientId: 'c2', blob: B1 }] });
      expect((await b.next()).type).toBe('pushed');
    });

    it('refuses wraps that miss a remaining device', async () => {
      const { a } = await threeDevices();
      a.send(revokeMessage(await rotated(), 'C', ['A']));
      const refusal = await a.next();
      expect(refusal).toMatchObject({ type: 'revoked', deviceId: 'C', refused: 'devicesChanged' });
      // The current list goes along, for the retry.
      expect((refusal.devices as { deviceId: string }[]).map((d) => d.deviceId)).toEqual(['A', 'B', 'C']);
    });

    it('refuses to revoke itself or a device it does not know', async () => {
      const { a } = await threeDevices();
      a.send(revokeMessage(await rotated(), 'A', ['B', 'C']));
      expect(await a.next()).toEqual({ type: 'revoked', deviceId: 'A', refused: 'unknownDevice' });
      a.send(revokeMessage(await rotated(), 'Z', ['A', 'B', 'C']));
      expect(await a.next()).toEqual({ type: 'revoked', deviceId: 'Z', refused: 'unknownDevice' });
    });

    it('rejects a revocation that does not move the key version on', async () => {
      const { a } = await threeDevices();
      const keys = { ...(await rotated()), newSyncWrap: sealed('wrap 1', 1) };
      a.send(revokeMessage(keys, 'C', ['A', 'B'], { version: 1 }));
      expect(await a.next()).toEqual({ type: 'error', code: 'invalid' });
      // Wraps sealed under another version than the new sync wrap.
      a.send(revokeMessage(await rotated(), 'C', ['A', 'B'], { version: 3 }));
      expect(await a.next()).toEqual({ type: 'error', code: 'invalid' });
    });

    it('refuses wraps whose tags miss a remaining device', async () => {
      const { a } = await threeDevices();
      const message = revokeMessage(await rotated(), 'C', ['A', 'B']);
      delete (message.deviceTags as Record<string, string>).B;
      a.send(message);
      expect(await a.next()).toMatchObject({ type: 'revoked', refused: 'devicesChanged' });
    });

    it('rejects a device registered without a tag', async () => {
      const acct = await newAccount();
      const x = await Client.open(acct.accountId);
      const { tag: _, ...untagged } = device('X');
      x.send({
        type: 'create',
        protocolVersion: 1,
        accountId: acct.accountId,
        authVerifier: acct.authVerifier,
        syncWrap: acct.syncWrap,
        device: untagged,
      });
      expect(await x.next()).toEqual({ type: 'error', code: 'invalid' });
    });

    it('refuses a revocation before a session opens', async () => {
      const { acct } = await threeDevices();
      const s = await Client.open(acct.accountId);
      s.send(revokeMessage(await rotated(), 'C', ['A', 'B']));
      expect(await s.next()).toEqual({ type: 'error', code: 'unauthorized' });
    });
  });
  describe('limits', () => {
    /** A sealed frame of about [chars] base64url characters. */
    function bigFrame(chars: number): string {
      return sealed('x'.repeat(Math.floor((chars * 3) / 4)));
    }

    /** Pushes about [chars] more of frames; returns the last reply, or the first refusal. */
    async function fill(a: Client, chars: number) {
      const frame = bigFrame(900_000);
      let reply: Record<string, unknown> = {};
      let sent = 0;
      let n = 0;
      while (sent < chars) {
        const count = Math.min(7, Math.ceil((chars - sent) / frame.length));
        a.send({
          type: 'push',
          frames: Array.from({ length: count }, () => ({ clientId: `c${n++}`, blob: frame })),
        });
        reply = await a.next();
        if (reply.type !== 'pushed') break;
        sent += count * frame.length;
      }
      return reply;
    }

    it('asks for a snapshot past the soft limit and refuses past the hard one', async () => {
      const acct = await newAccount();
      const { a } = await create(acct);
      a.send({ type: 'push', frames: [{ clientId: 'small', blob: A1 }] });
      expect((await a.next()).compact).toBeUndefined();

      const soft = await fill(a, FRAME_COMPACT_CHARS);
      expect(soft).toMatchObject({ type: 'pushed', compact: true });
      const hard = await fill(a, FRAME_LIMIT_CHARS);
      expect(hard).toEqual({ type: 'error', code: 'full' });

      // A snapshot covering the head frees the space.
      const head = await runInDurableObject(
        bindings.ACCOUNT.get(bindings.ACCOUNT.idFromName(acct.accountId)),
        async (_, state) =>
          state.storage.sql.exec<{ head: number }>('SELECT head FROM account WHERE id = 1').one().head,
      );
      a.send({ type: 'snapshot', coversSeq: head, blob: SNAP });
      expect((await a.next()).type).toBe('stored');
      a.send({ type: 'push', frames: [{ clientId: 'after', blob: A1 }] });
      const after = await a.next();
      expect(after.type).toBe('pushed');
      expect(after.compact).toBeUndefined();
    });

    it('caps the devices of an account; a listed one may enroll again', async () => {
      const acct = await newAccount();
      await create(acct);
      for (let i = 1; i < MAX_DEVICES; i++) await enroll(acct, `D${i}`);
      const extra = await Client.open(acct.accountId);
      extra.send({ type: 'enroll', protocolVersion: 1, accountId: acct.accountId, authSecret: acct.authSecret, device: device('X') });
      expect(await extra.next()).toEqual({ type: 'error', code: 'tooManyDevices' });
      const again = await enroll(acct, 'D1');
      expect(again.welcome.type).toBe('welcome');
    });

    it('refuses to give a listed device another key', async () => {
      const acct = await newAccount();
      await create(acct);
      const b = await enroll(acct, 'B');
      const bToken = b.welcome.token as string;
      // A holder of the sync key posing as B with a key of its own would
      // otherwise receive B's keys at the next revocation.
      const taker = await Client.open(acct.accountId);
      taker.send({
        type: 'enroll',
        protocolVersion: 1,
        accountId: acct.accountId,
        authSecret: acct.authSecret,
        device: device('B', encodeBase64Url(randomBytes(32))),
      });
      expect(await taker.next()).toEqual({ type: 'error', code: 'deviceTaken' });
      // B keeps its key and its token.
      const b2 = await Client.open(acct.accountId);
      b2.send({ type: 'hello', protocolVersion: 1, accountId: acct.accountId, deviceId: 'B', token: bToken, cursor: 0 });
      const welcome = await b2.next();
      expect(welcome.type).toBe('welcome');
      const listed = (welcome.devices as { deviceId: string; publicKey: string }[]).find((d) => d.deviceId === 'B');
      expect(listed?.publicKey).toBe(device('B').publicKey);
    });

    it('deletes an account no device opened for the idle period', async () => {
      const acct = await newAccount();
      const { a, token } = await create(acct);
      a.close();
      const stub = bindings.ACCOUNT.get(bindings.ACCOUNT.idFromName(acct.accountId));

      // Recently active: the check only moves on.
      expect(await runDurableObjectAlarm(stub)).toBe(true);
      const kept = await Client.open(acct.accountId);
      kept.send({ type: 'hello', protocolVersion: 1, accountId: acct.accountId, deviceId: 'A', token, cursor: 0 });
      expect((await kept.next()).type).toBe('welcome');
      kept.close();

      await runInDurableObject(stub, async (_, state) => {
        state.storage.sql.exec('UPDATE usage SET last_active = ?', Date.now() - IDLE_MS - 1);
      });
      // Closed sockets may linger until the runtime drops them.
      await runInDurableObject(stub, async (_, state) => {
        for (const ws of state.getWebSockets()) ws.serializeAttachment({ source: 'gone' });
      });
      expect(await runDurableObjectAlarm(stub)).toBe(true);

      const gone = await Client.open(acct.accountId);
      gone.send({ type: 'hello', protocolVersion: 1, accountId: acct.accountId, deviceId: 'A', token, cursor: 0 });
      expect(await gone.next()).toEqual({ type: 'error', code: 'unauthorized' });
      // The id is free again.
      const { token: fresh } = await create(acct);
      expect(fresh).toMatch(/^[A-Za-z0-9_-]{43}$/);
    });

    it('limits the accounts one source creates per hour', async () => {
      const source = '203.0.113.50';
      const attempt = async (from: string) => {
        const acct = await newAccount();
        const c = await Client.open(acct.accountId, from);
        c.send({ type: 'create', protocolVersion: 1, accountId: acct.accountId, authVerifier: acct.authVerifier, syncWrap: acct.syncWrap, device: device('A') });
        return (await c.next()).type === 'welcome' ? 'ok' : 'refused';
      };
      for (let i = 0; i < MAX_CREATES_PER_HOUR; i++) expect(await attempt(source)).toBe('ok');
      const over = await newAccount();
      const c = await Client.open(over.accountId, source);
      c.send({ type: 'create', protocolVersion: 1, accountId: over.accountId, authVerifier: over.authVerifier, syncWrap: over.syncWrap, device: device('A') });
      expect(await c.next()).toEqual({ type: 'error', code: 'rateLimited' });
      expect(await attempt('203.0.113.51')).toBe('ok');
    });

    it('counts creates again after the limiter clears itself', async () => {
      const source = '203.0.113.60';
      const attempt = async () => {
        const acct = await newAccount();
        const c = await Client.open(acct.accountId, source);
        c.send({ type: 'create', protocolVersion: 1, accountId: acct.accountId, authVerifier: acct.authVerifier, syncWrap: acct.syncWrap, device: device('A') });
        return (await c.next()).type;
      };
      expect(await attempt()).toBe('welcome');
      const limiter = bindings.CREATES.get(bindings.CREATES.idFromName(creatorKey(source)));
      expect(await runDurableObjectAlarm(limiter)).toBe(true);
      // The same instance, still in memory, serves the next create.
      expect(await attempt()).toBe('welcome');
    });

    it('counts an IPv6 source by its /64', () => {
      expect(creatorKey('2001:db8:1:2:3:4:5:6')).toBe('2001:db8:1:2::/64');
      expect(creatorKey('2001:db8::1')).toBe('2001:db8:0:0::/64');
      expect(creatorKey('2001:DB8:0001:2::9')).toBe('2001:db8:1:2::/64');
      expect(creatorKey('192.0.2.1')).toBe('192.0.2.1');
    });
  });
});
