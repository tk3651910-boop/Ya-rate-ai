# Ya Rate AI — Architecture (`replica-architect`)

Supersedes the earlier Capacitor-only shell with a unified **React Native / Expo + Web / PWA** architecture.

## 1. Stack (One Database, No Microservices)

| Layer | Choice | Why |
| --- | --- | --- |
| Mobile & Web Client | **React Native + Expo SDK + Expo Router** (iOS, Android, Web export) | Single TypeScript codebase with native mobile UX and static PWA web build |
| Styling & Tokens | **NativeWind / StyleSheet** wired to `replica/design/tokens.json` | Strict token-only theming across iOS, Android, and Web |
| Server State & Cache | **TanStack Query v5** persisted to **MMKV** (native) / **IndexedDB** (web PWA) | Stale-while-revalidate feed/task caching and automatic retry backoff |
| Client / UI State | **Zustand** (locale `bn`/`en`, active model `gpt-6.3-astra`, fallback flags, modal sheets) | Zero boilerplate, instant synchronous BN/EN switching |
| Auth & Secrets | **Supabase Auth** + `expo-secure-store` (native) / httpOnly Secure cookie (web) | Short-lived JWT + rotating refresh tokens with reuse detection |
| Database | **PostgreSQL** (Supabase / Neon) with Row-Level Security (RLS) | Native `BIGINT`/`NUMERIC(30,0)`, `FOR UPDATE` row locks, strict isolation |
| Background Jobs | **Inngest / Trigger.dev** (or Postgres-backed worker) | Retries, dead-letter queue, approval pause, scheduled monitors |
| Push Notifications | **Expo Push Service** (APNs + FCM) + **Web Push (VAPID)** | Alerts for completed background steps and `yarate://approve/:id` deep links |
| Model Router | Server-side gateway: `gpt-6.3-astra` primary → `ya-lite-free` auto-fallback | Fails over on HTTP 429, quota=0, timeout >8s, or constrained network |

## 2. Client Architecture (React Native / Expo + Web/PWA)

```text
app/
├── (auth)/splash-auth.tsx        # S01 Splash/Auth (BN/EN picker, OAuth, Magic Link)
├── (tabs)/
│   ├── _layout.tsx               # 5-tab bar (Chat, Tasks, Wallet, Connectors, Settings)
│   ├── index.tsx                 # S03 Agent Chat (with quick switch to S02 Home Feed)
│   ├── tasks.tsx                 # S04 Task Queue (Pending / Active / Done / Failed)
│   ├── wallet.tsx                # S06 Dual-Ledger Wallet & Redeem
│   ├── connectors.tsx            # S07 Least-Privilege Connectors
│   └── settings.tsx              # S08 Settings / Profile / Delete Account
├── modal/
│   ├── approval/[id].tsx         # S05 Mandatory One-Time Approval Sheet
│   └── router.tsx                # S09 Model Router Sheet
src/
├── store/                        # Zustand slices (uiStore, routerStore)
├── cache/                        # TanStack Query persister (MMKV native / IndexedDB web)
├── outbox/                       # Offline mutation queue (chat drafts, pause/revoke only)
└── lib/                          # apiClient (token refresh interceptor), i18n, BigInt formatter
```

## 3. Local State, Cache & Offline Outbox

- **Query Cache (`TanStack Query` + `MMKV` / `IndexedDB`):** Feed digest, task list, connector scopes, and last-known dual-ledger balances persist locally with `staleTime: 30s` and `gcTime: 24h`.
- **Zustand Persisted Slice:** `locale` (`bn`/`en`), `preferredModel` (`gpt-6.3-astra` | `ya-lite-free` | `auto-smart`), `autoFallbackEnabled`.
- **Offline Outbox (Safe-Only Queue):** Allows queuing **chat drafts** and **connector pause/revoke** locally when offline. **Hard-blocks** `S05 Approval Sheet` execution and `S06 Redeem Code` submission while offline to prevent blind or double-credited actions.

## 4. Background Push & Job Sync

- **Token Registration:** On login, client registers `push_token` + `device_fingerprint_hash` in `devices` via `POST /api/devices`.
- **Server Job Lifecycle:**
  1. Agent task runs asynchronously in worker (`queued` → `running`).
  2. Before any external write (`email`, `calendar`, `shopping`, `file`), worker persists payload in `tasks` (`status='awaiting_approval'`) and emits an Expo/Web Push notification carrying `{ url: "yarate://approve/:taskId" }`.
  3. Tapping the notification opens `S05 Approval Sheet` and fetches fresh live payload—**never auto-approves on tap**.
- **Foreground Reconciliation:** App `AppState` `'active'` listener (or PWA `visibilitychange`) invalidates `tasks`, `user_wallets`, and `audit_logs` queries.
- **Native Background Refresh:** `expo-background-fetch` / `WorkManager` refreshes `S02 Home Feed` opportunistically; Service Worker caches app shell offline on Web/PWA.

## 5. Auth & Token Refresh Flow

1. **Sign-in:** Email/Magic Link or Google/Apple OAuth issues a **15-min Access JWT** and **30-day Rotating Refresh Token**.
2. **Storage:**
   - iOS / Android: `expo-secure-store` (Keychain / Android Keystore).
   - Web / PWA: `httpOnly; Secure; SameSite=Lax` cookies (no tokens in `localStorage`).
3. **Single-Flight Refresh Interceptor:** On HTTP `401`, `apiClient` pauses concurrent requests behind one refresh mutex calling `POST /api/auth/refresh`, updates the stored token pair, and replays queued calls once.
4. **Revocation & Reuse Detection:** Refresh token reuse or logout revokes the device row in `devices` (`revoked_at = now()`) and clears local MMKV/IndexedDB caches. Account deletion (`DELETE /api/users/me`) cascades across all tables.

## 6. API Routes by Flow

| Method & Path | Purpose | Auth | Flow |
| --- | --- | --- | --- |
| `POST /api/auth/refresh` | Rotate JWT + refresh token pair (single-flight) | Refresh Token | S01 |
| `POST /api/devices` | Register/update device hash, platform & push token | User | Push/Anti-abuse |
| `POST /api/agents/chat` | Route prompt via `gpt-6.3-astra` + auto `ya-lite-free` fallback | User | F01, F03 |
| `GET /api/tasks?status=` | Fetch Task Queue & Home Feed items | User | F01 |
| `POST /api/tasks/:id/approve` | One-time approve or reject external action (`idempotency_key`) | User | F01 |
| `GET /api/wallets` | Return dual-ledger `promo_display` + `compute` string balances | User | F04 |
| `POST /api/wallets/redeem` | Atomic promo code RPC (`FOR UPDATE`, 5/min rate limit, anti-abuse) | User + RateLimit | F04 |
| `GET /api/audit-logs` | Paginated immutable user action & security trail | User | S04, S08 |
| `DELETE /api/users/me` | Full cascading account deletion (Apple/GDPR) | User | S08 |

## 7. PostgreSQL Schema Summary
See `replica/schema.sql`: **8 core tables** (`users`, `devices`, `user_wallets`, `redeem_codes`, `code_redemptions`, `agents`, `tasks`, `audit_logs`), strict RLS, `BIGINT` dual-ledger balances, `FOR UPDATE` atomic redeem RPC.

## 8. Thin Vertical Slice Order

1. **Slice 1 — Shell & Auth (`S01`, `S08`):** Expo Router + Web/PWA shell, `users` + `devices` tables, BN/EN Zustand store, `POST /api/auth/refresh`.
2. **Slice 2 — Core Approval Loop (`S03`, `S05`, `S04`):** `agents`, `tasks`, `audit_logs` tables, `POST /api/agents/chat` (Model Router with `gpt-6.3-astra` + fallback), `POST /api/tasks/:id/approve`.
3. **Slice 3 — Dual-Ledger Wallet (`S06`):** `user_wallets`, `redeem_codes`, `code_redemptions`, atomic `redeem_code_atomic` RPC, rate-limit & anti-abuse checks.
4. **Slice 4 — Home Feed, Connectors & Push (`S02`, `S07`, `S09`):** `BGTask` / Web Push deep links (`yarate://approve/:id`), offline outbox, full Model Router sheet.
