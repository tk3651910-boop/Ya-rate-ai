# Ya Rate AI — Structured Bug Report (`replica-test`)

## Fixed During Build / Design Verification

### BUG-001 — Input border contrast below WCAG 3:1 UI floor on elevated dark surface
- **Severity:** S3 (accessibility failure on modal input boundary)
- **Found via:** `contrast.py replica/design/tokens.json`
- **Steps:** Evaluate `#5B6B82` (`border-input`) on `#1A222E` (`surface-elevated`)
- **Expected:** `>= 3.0:1` WCAG 2.2 AA UI component contrast
- **Actual:** `2.95:1` (FAIL)
- **Fix:** Lightened `border-input` token to `#687992` -> verified **3.61:1 PASS** (`21 pairs, 0 failing AA`).

## Open S1 / S2 Bugs
- **S1:** None reproduced.
- **S2:** None reproduced.

## To Check (Requires Live Playwright / Native Runtime + Postgres)
- Concurrent `POST /api/wallets/redeem` load test (10 parallel requests) against live Supabase Postgres to empirically confirm zero double-credits.
- Real iOS Safari / Android Chrome orientation switch (`390×844` ↔ `844×390`) with virtual keyboard open inside `S03` Chat composer and `S05` Approval Sheet.
- Live Expo Push notification tap from killed app state opening `yarate://approve/:id`.
- Upstash/Redis replacement check for in-memory rate-limit `buckets` before multi-instance deployment.
