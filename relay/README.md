# audiflow relay

The relay for opt-in sync: a Cloudflare Worker with one Durable Object per account. It orders, stores, and fans out sealed frames and keeps the latest compacted snapshot. Every value it holds is ciphertext; it reads routing fields only, and the clear key version in each sealed blob's header, to refuse one sealed under a key a revocation retired.

Design: [`docs/architecture/user-data-sync.md`](../docs/architecture/user-data-sync.md) and [`docs/plans/2026-11-20-sync-plan.md`](../docs/plans/2026-11-20-sync-plan.md) (protocol P6). The Dart side of the protocol is `packages/audiflow_domain/lib/src/features/sync/protocol/sync_messages.dart`; the two must agree field for field.

## Develop

```sh
npm ci
npm test          # Vitest inside the Workers runtime (Miniflare)
npm run typecheck
npm run dev       # local relay on http://localhost:8787
```

Clients connect to `GET /v1/connect?account=<accountId>` with a WebSocket upgrade.

Limits (design doc, Relay limits): frames per account (`compact` on `pushed`, then `full`), 16 devices per account, deletion of accounts idle for 180 days, and 10 account creates per source and hour, counted by the `CreateLimiter` Durable Object.

## Deploy

Each app flavor talks to its own relay, so test accounts never share storage or quota with prod. `wrangler.jsonc` keeps prod at the top level and the others under `env`:

| Flavor | Command | Worker |
|--------|---------|--------|
| prod | `npm run deploy:prod` | `audiflow-relay` |
| stg | `npm run deploy:stg` | `audiflow-relay-stg` |
| dev | `npm run deploy:dev` | `audiflow-relay-dev` |

Deploying needs `npx wrangler login` to the owner's Cloudflare account. Each Worker is served at `https://<worker>.<account subdomain>.workers.dev`; put that URL in the flavor's `.env.<flavor>` as `SYNC_RELAY_URL` (the app turns `https` into `wss`). For a local relay, `npm run dev` serves `http://localhost:8787`, which the Android emulator reaches as `http://10.0.2.2:8787`.

CI runs the type check and tests on every pull request that touches `relay/` (`.github/workflows/relay-tests.yml`).
