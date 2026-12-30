# Ya Rate AI — Expanded Recon Map (`replica-recon`)

Clean-room functional and UX reconnaissance for **Ya Rate AI** (cross-platform mobile-first iOS, Android, and PWA web app inspired by Meta Muse AI's proactive agent workflows).

## 1. Scope & Sources

| Field | Decision |
| --- | --- |
| Reference category | Proactive personal AI agent (public UX patterns from Meta Muse AI) |
| Target platforms | iOS, Android, and PWA Web (offline-capable mobile-first) |
| Core slice | Splash/Auth -> Home Feed -> Agent Chat -> Task Queue -> Approval Sheet -> Redeem Wallet Modal -> Connectors -> Settings |
| Primary audience | Bilingual Bengali/English mobile-first users requiring offline resilience, transparent dual-ledger credits, and mandatory human approval |

## 2. Mobile Screen Inventory (S01–S08 + S09 Router Sheet)

| ID | Screen | Route / Trigger | Purpose | Key Components | States |
| --- | --- | --- | --- | --- | --- |
| **S01** | **Splash / Auth** | `/auth` (cold launch) | App bootstrap, language selection (`বাংলা` / `EN`), session check, email/OAuth sign-in, guest offline preview | Brand shield mark, locale toggle, Email/Magic Link form, Google/Apple Sign-In buttons, privacy notice | `booting`, `unauthenticated`, `loading`, `error`, `offline-cached-session` |
| **S02** | **Home Feed** | `/feed` (or Tab 1 header toggle) | Proactive daily digest: upcoming reminders, suggested actions, low-quota alerts, recent agent outcomes | Digest cards, quick-launch action chips, fallback model banner, pending approval strip | `empty`, `loading-skeleton`, `filled`, `offline-stale`, `error` |
| **S03** | **Agent Chat** | `/chat` (Tab 1) | Conversational proactive agent interface, multi-step goal drafting, model badge, voice/text input | Header model pill, BN/EN toggle, message bubbles, inline approval cards, composer bar | `empty`, `streaming`, `filled`, `offline-queued`, `quota-fallback`, `error` |
| **S04** | **Task Queue** | `/tasks` (Tab 2) | Track background goals, scheduled monitors, queued offline intents, and pending approvals | Segmented filter (`Pending` / `Active` / `Completed` / `Failed`), progress bars, pause/resume, retry, audit log | `empty`, `loading`, `filled`, `paused`, `offline-queued`, `error` |
| **S05** | **Approval Sheet** | Modal overlay (`yarate://approve/:id`) | Mandatory human-in-the-loop sign-off before any external action (email, calendar, shopping, file edits) | Risk badge (`medium`/`high`/`critical`), verbatim payload diff, **Approve Once**, **Edit**, **Reject**, idempotency stamp | `pending`, `submitting`, `approved`, `rejected`, `expired`, `offline-blocked` |
| **S06** | **Redeem Wallet Modal** | `/wallet` (Tab 3) & `yarate://wallet/redeem` | Dual-ledger balance (`promo_display` billion-scale + `compute` metered) and atomic promo code redemption | BigInt-safe dual balance cards, uppercase code input, atomic status banner, 429 cooldown timer, ledger history | `filled`, `redeeming`, `invalid`, `expired`, `duplicate`, `rate-limited`, `abuse-blocked` |
| **S07** | **Connectors** | `/connectors` (Tab 4) | Connect external apps with granular least-privilege scopes (never silent "Allow Always" for writes) | Provider cards (Gmail, Calendar, Shopping, Files, WhatsApp), scope selector (`read_only` / `draft_only` / `approve_required`), revoke switch | `connected`, `disconnected`, `oauth-pending`, `permission-revoked`, `error` |
| **S08** | **Settings / Profile** | `/settings` (Tab 5) | Language (`bn`/`en`), Model Router (`gpt-6.3-astra` + auto free/light fallback), privacy, notifications, audit export, account deletion | User card, model picker trigger, fallback toggles, quiet hours, JSON export, two-step Delete Account modal | `filled`, `saving`, `deleting`, `error` |
| **S09** | **Model Router Sheet** | Modal from header / S08 | Select `gpt-6.3-astra`, `ya-lite-free`, or `auto-smart`, view quota meter and network status | Model option cards, quota bar, fallback reason indicator | `normal`, `quota-constrained`, `network-constrained` |

## 3. Deep Link Scheme (`yarate://` & Universal Links `https://yarate.app`)

| Deep Link / Universal Path | Target Screen | Auth Gate | Behavior / Fallback |
| --- | --- | --- | --- |
| `yarate://auth/callback?code=...` | S01 Splash/Auth | Public | Completes OAuth/magic link exchange; redirects to S03 Chat (or error toast if expired) |
| `yarate://feed` | S02 Home Feed | Required | Opens proactive digest; unauthenticated users routed to S01 with return URL |
| `yarate://chat?prompt=...&model=...` | S03 Agent Chat | Required | Pre-fills composer (never auto-sends without tap) and selects requested model if allowed |
| `yarate://tasks?filter=pending` | S04 Task Queue | Required | Jumps directly to filtered tab (`pending`, `active`, `completed`) |
| `yarate://approve/:approvalId` | S05 Approval Sheet | Required + Biometric/Re-auth optional | Fetches live payload from server; refuses execution if offline or already decided/expired |
| `yarate://wallet/redeem?code=BANGLA1B` | S06 Redeem Wallet Modal | Required | Pre-fills promo code field **without auto-redeeming** to prevent clickjacking/CSRF abuse |
| `yarate://connectors/:provider` | S07 Connectors | Required | Scrolls to provider card (e.g., `gmail`, `google_calendar`) and highlights scope selector |
| `yarate://settings/router` | S08 -> S09 Model Router | Required | Opens Model Router sheet directly |

## 4. Offline & Background States Matrix

| Surface / Capability | Online (Normal) | Slow / Metered Network | Offline (No Connection) | App Backgrounded / Killed |
| --- | --- | --- | --- | --- |
| **S01 Auth & Session** | Live token refresh | Cached JWT used; background refresh | Allow read-only access to cached local shell | Secure token retained; biometric unlock on resume |
| **S02 Home Feed** | Live digest fetch | Serve stale-while-revalidate cache + subtle sync badge | Show last cached digest with `Offline` pill | Background fetch refreshes digest opportunistically (iOS BGAppRefresh / Android WorkManager) |
| **S03 Agent Chat** | `gpt-6.3-astra` primary | Auto-fallback to `ya-lite-free` (if `autoFallback=true`) | Queue user message in IndexedDB/SQLite outbox; draft stays editable | Push notification on task progress or approval needed |
| **S04 Task Queue** | Live status + progress sync | Poll backoff (30s) | Read cached task list; mark queued actions as `waiting_for_network` | Background workers continue server-side monitoring; pause before any external write |
| **S05 Approval Sheet** | Executes via server with `idempotency_key` | Shows spinner with timeout guard (never double-submits) | **Hard-blocked**: `Approve Once` disabled offline to prevent blind/stale external writes | Local push notification opens `yarate://approve/:id` — never auto-approves on tap |
| **S06 Wallet / Redeem** | Atomic server RPC (`FOR UPDATE`) | Timeout guard + idempotency key prevents double credit | **Hard-blocked**: displays cached balances as `Read-only (Offline)`; redeem disabled | Ledger balances refresh on foreground resume |
| **S07 Connectors** | Live OAuth & scope update | Retry queue for revoke/downgrade | Local `Pause Connector` queued immediately; reconnect requires online | Background sync stops immediately if revoked server-side |

## 5. Primary User Flows & Edge Cases

- **F01 Proactive Action Approval:** `S03 Chat` -> agent drafts plan -> `S05 Approval Sheet` -> `Approve Once` -> `S04 Task Queue` (3 taps). Edges: double-tap (idempotency), expired request, offline block, reject.
- **F02 Cold Launch & Auth:** `S01 Splash` -> pick `বাংলা`/`EN` -> OAuth/Email -> `S02 Home Feed` (2 taps). Edges: expired magic link, no network on launch.
- **F03 Model Router Failover:** `S03` pill -> `S09 Router Sheet` -> `gpt-6.3-astra` -> quota/network constraint -> auto-switches to `ya-lite-free` with visible banner.
- **F04 Dual-Ledger Redeem:** `S06 Wallet` -> enter code -> atomic server validation -> `promo_display` or `compute` credited independently (2 taps). Edges: duplicate, expired, invalid, 5/min 429 limit, abuse flag.
- **F05 Least-Privilege Connector:** `S07 Connectors` -> toggle provider -> pick `read_only` / `draft_only` / `approve_required` (2 taps). Zero "Allow Always" for writes.

## 6. Inferred Data Model Summary
`users`, `model_configs`, `messages`, `tasks`, `approval_requests`, `wallet_accounts` (`BIGINT` dual-ledger), `wallet_ledger_entries`, `redeem_codes`, `redeem_attempts`, `connectors`, `offline_outbox` (local client queue).

## 7. Out of Scope / Cannot Clone
- Proprietary Meta `Muse Spark` weights & cloud VM sandbox
- Private/internal third-party social graph APIs
- Licensed realtime video avatar infra
