# Ya Rate AI — Backend Checklist (`replica-backend`)

- [x] Mobile-ready JSON API (`backend/server.ts`) with Zod validation on every route
- [x] JWT Bearer + rotating Refresh Token (`POST /api/auth/refresh`) with token-reuse device revocation
- [x] Atomic redeem-code SQL RPC (`backend/migrations/002_atomic_redeem.sql`): `pg_advisory_xact_lock` per-user lock, `SELECT ... FOR UPDATE`, expiry, `max_uses`, `per_user_limit`, `per_device_limit`, `BIGINT` billion-scale `display_credits`
- [x] Idempotency-Key header enforced on `/api/wallets/redeem` (returns cached replay on retry) and `/api/tasks/:id/approve`
- [x] Device, user, and hashed-IP sliding-window rate limits (returns `429` + `Retry-After`)
- [x] Model Router (`POST /api/agents/chat`) with `gpt-6.3-astra` timeout/quota/network auto-fallback to `ya-lite-free`
- [x] Push notifications (`POST /api/devices` + Expo Push API helper deep-linking `yarate://approve/:id` / `yarate://tasks`)
- [x] Cascading account deletion (`DELETE /api/users/me`)
- [ ] User step: Replace in-memory `buckets` rate limiter with Upstash/Redis before multi-instance production scaling
- [ ] User step: Add real Supabase, Model Router, Stripe test keys, and Google OAuth credentials in `.env`
