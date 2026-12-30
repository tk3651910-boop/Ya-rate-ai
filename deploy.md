# Ya Rate AI — Production Deploy & Preflight Checklist (`replica-deploy`)

> **Go-live rule:** Nothing is deployed automatically. Complete the user-owned account, key, DNS, and store signing steps below before promoting to production.

## 1. Preflight Gate (Verified 2026-12-30)

| Gate | Command | Result |
| --- | --- | --- |
| **Design contrast** | `contrast.py replica/design/tokens.json` | **PASS** (`21 pairs, 0 failing AA`) |
| **Feature parity** | `parity.py replica/features.csv` | **PASS** (`92.0 / 100`, `7/7 must-haves done`) |
| **Rebrand sweep** | `sweep.py . --config replica/brand.json` | **PASS** (`Clean`, zero leftover names/domains/colors) |
| **Store listing lint** | `listing.py replica/launch/listing.json` | **PASS** (`0 errors, 0 warnings`) |
| **Open S1 / S2 bugs** | `replica/bugs.md` | **PASS** (`0 open S1/S2`) |
| **E2E tests** | `npx playwright test e2e/ya-rate-ai.spec.ts` | **To run locally/CI** (sandbox has no npm/browser install; run with `API_URL` + `TEST_JWT` to activate `F02-E1` race test) |
| **Privacy & Terms URLs** | `https://yarate.app/privacy`, `https://yarate.app/terms`, `https://yarate.app/support` | **To publish** (list processors: Supabase, Stripe, Resend, Sentry, model gateway) |

## 2. Production API, Database & Env Secrets
1. Create a **separate production Supabase project** with daily backups enabled.
2. Run `replica/schema.sql` then `backend/migrations/002_atomic_redeem.sql` via CI migration step.
3. Deploy `backend/server.ts` (Fly.io / Render / Vercel Functions) with **Redis/Upstash** backing the rate-limit buckets.
4. Set production env vars matching `.env.example`:
   `PORT`, `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY`, `MODEL_ROUTER_API_KEY`, `GPT_6_3_ASTRA_ENDPOINT`, `YA_LITE_FREE_ENDPOINT`, `STRIPE_SECRET_KEY`, `STRIPE_WEBHOOK_SECRET`, `RESEND_API_KEY`, `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET`, `SENTRY_DSN`.

## 3. Domain, Email DNS & Universal / OAuth Deep Links

| Record | Name | Value |
| --- | --- | --- |
| `A` | `@` | Host apex IP (e.g. Vercel / Fly) |
| `CNAME` | `www` | Host target (`cname.vercel-dns.com`) |
| `TXT` | `@` / selector | Email provider **SPF**, **DKIM**, and `DMARC` (`v=DMARC1; p=none; rua=mailto:ops@yarate.app`) |

- **OAuth Redirect URIs:**
  - Web/PWA: `https://yarate.app/auth/callback`
  - iOS / Android: `yarate://auth/callback`
- **Universal Links:** Host `/.well-known/apple-app-site-association` (Apple Team ID + `ai.yarate.mobile`) and `/.well-known/assetlinks.json` (Android SHA-256 fingerprint + `ai.yarate.mobile`) so `https://yarate.app/approve/:id` opens `S05`.

## 4. Crash & Analytics Monitoring
- **Sentry:** Initialize `@sentry/react-native` (mobile) and `@sentry/node` (API) with `SENTRY_DSN` and PII scrubbing enabled (strip prompts, tokens, emails, and redeem codes from logs).
- **Analytics:** Use a privacy-friendly cookie-less tool (Plausible / PostHog cloud with cookieless mode) tracking funnel events only (`auth_completed`, `task_approved`, `model_fallback_triggered`, `redeem_outcome`).
- **Uptime & Alerts:** Health monitor on `GET /api/health` and `POST /api/agents/chat` synthetic check alerting ops email/phone.

## 5. TestFlight & Google Play Builds (`ai.yarate.mobile`)
```bash
# Install & sign via your Apple Developer ($99/yr) & Google Play ($25 once) accounts
npx eas build --platform ios --profile production
npx eas submit --platform ios --latest      # TestFlight internal testing

npx eas build --platform android --profile production
npx eas submit --platform android --latest  # Google Play Internal Testing
```
- Attach App Store / Play review notes with a dedicated demo account and a pre-seeded `BANGLA1B` test code + pending Approval Sheet so reviewers can verify the approval-first flow.
