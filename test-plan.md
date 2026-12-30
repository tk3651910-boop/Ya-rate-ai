# Ya Rate AI — Mobile Test Plan (`replica-test`)

Target: `ya-rate-ai-dark.html` / Expo Web PWA & `backend/server.ts` (`002_atomic_redeem.sql`).

| Case ID | Flow | Scenario | Expected Result | Type |
| --- | --- | --- | --- | --- |
| **F01-H1** | Login (`S01`) | Enter valid email & tap **Continue with Email** | Enters `S03` Chat; email persists in `S08` Settings | Happy |
| **F01-N1** | Login (`S01`) | Submit invalid email (`not-an-email`) | Inline error shown; stays on `S01` | Negative |
| **F01-H2** | Login (`S01`) | Switch `EN` -> `বাং` on Splash | Auth subtitle, buttons, and footer switch immediately | Happy |
| **F02-H1** | Redeem (`S06`) | Redeem `BANGLA1B` | `promo_display` increments `+1,000,000,000` (`13,500,000,000`); `compute` stays `420` | Happy |
| **F02-N1** | Redeem (`S06`) | Redeem `BANGLA1B` a second time | Blocked with `Duplicate blocked (idempotency lock)` | Negative |
| **F02-N2** | Redeem (`S06`) | Redeem `EXPIRED25` | Blocked with `Code expired.` | Negative |
| **F02-E1** | Redeem (`S06`) | Fire 2 concurrent `POST /api/wallets/redeem` calls with same code & different keys | `pg_advisory_xact_lock` + `FOR UPDATE` commits **exactly 1** credit; second returns `already_redeemed` | Edge / Race |
| **F02-N3** | Redeem (`S06`) | Submit 6 attempts inside 60s | 6th attempt returns `429 Rate limited` | Negative |
| **F02-N4** | Redeem (`S06`) | Redeem `BOTSPAM` | Returns `403 Anti-abuse block` | Negative |
| **F03-E1** | Offline -> Online | Toggle Offline ON -> send chat -> open Approval Sheet -> try Redeem | Chat bubble tagged `Queued (Offline)`; `Approve Once` button **disabled**; Redeem blocked | Edge |
| **F03-H1** | Offline -> Online | Toggle Offline OFF -> tap **Approve Once** & retry failed task | Approval succeeds once; failed task moves back to `Active` | Happy |
| **F04-H1** | Task Approval | Tap `Draft Email` -> `Review & Approve` -> `Approve Once` | Modal opens with risk badge & verbatim payload; moves to `Done`; badge decrements | Happy |
| **F04-N1** | Task Approval | Tap `Reject` inside `S05` | Task removed from `Pending`; zero external execution | Negative |
| **F05-H1** | Model Router | Select `gpt-6.3-astra`, toggle **Simulate Quota = 0** | Pill & banner switch to `ya-lite-free` (amber fallback); 0 compute deducted | Happy |
| **F06-E1** | Layouts | Portrait `390×844` & Landscape `844×390` | Bottom tab bar & composer remain reachable with zero horizontal overflow | Edge |
