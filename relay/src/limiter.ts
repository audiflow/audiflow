import { DurableObject } from 'cloudflare:workers';

import type { Env } from './index';

/** Accounts one source may create per hour. */
export const MAX_CREATES_PER_HOUR = 10;
const HOUR = 3_600_000;

/**
 * Counts the accounts one source created in the last hour, one object per
 * source (see [creatorKey]). Each account is its own Durable Object, so
 * only a shared one can see a source creating many. Creating is the one
 * step that needs no secret, and every account stores data: the limit
 * bounds what a script can make the relay hold. Generous enough for many
 * users behind one carrier NAT, each of whom creates one account ever.
 */
export class CreateLimiter extends DurableObject<Env> {
  private readonly sql: SqlStorage;

  constructor(ctx: DurableObjectState, env: Env) {
    super(ctx, env);
    this.sql = ctx.storage.sql;
    this.createSchema();
  }

  private createSchema(): void {
    this.sql.exec('CREATE TABLE IF NOT EXISTS created (at INTEGER NOT NULL)');
  }

  /** Records a create and returns true, or false when over the limit. */
  async take(): Promise<boolean> {
    const now = Date.now();
    this.sql.exec('DELETE FROM created WHERE at <= ?', now - HOUR);
    const count = this.sql
      .exec<{ n: number }>('SELECT COUNT(*) AS n FROM created')
      .one().n;
    if (MAX_CREATES_PER_HOUR <= count) return false;
    this.sql.exec('INSERT INTO created (at) VALUES (?)', now);
    // A source that stops creating leaves nothing behind.
    await this.ctx.storage.setAlarm(now + HOUR);
    return true;
  }

  override async alarm(): Promise<void> {
    await this.ctx.storage.deleteAll();
    // This instance may stay in memory and count the next create.
    this.createSchema();
  }
}

/**
 * The source a create counts against: the address for IPv4, the /64 for
 * IPv6, since one host there holds a whole /64 and can rotate within it.
 */
export function creatorKey(ip: string): string {
  if (!ip.includes(':')) return ip;
  const [head = '', tail] = ip.split('::');
  const h = head === '' ? [] : head.split(':');
  const t = tail === undefined || tail === '' ? [] : tail.split(':');
  const groups =
    tail === undefined ? h : [...h, ...Array<string>(Math.max(0, 8 - h.length - t.length)).fill('0'), ...t];
  const prefix = groups.slice(0, 4).map((g) => parseInt(g === '' ? '0' : g, 16).toString(16));
  return `${prefix.join(':')}::/64`;
}
