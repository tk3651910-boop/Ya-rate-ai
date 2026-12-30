# Ya Rate AI — Build Log (`replica-build`)

Fresh dark-mode build using verified `tokens.json` (electric cyan `#22D3EE` / amber `#FBBF24`, dark surface `#0A0E14`, `border-input: #687992`, 21/21 AA/AAA pass).

| Order | Screen / Slice | Date | Status | States Built |
| --- | --- | --- | --- | --- |
| 1 | App Shell & 5-Tab Nav | 2026-12-30 | done | Safe-area insets, 48px touch targets, BN/EN live switch, offline & fallback banners |
| 2 | `S01` Splash / Auth | 2026-12-30 | done | Boot, BN/EN picker, Email validation error, OAuth demo trigger |
| 3 | `S06` Redeem Wallet Sheet | 2026-12-30 | done | Dual-ledger BigInt balances, atomic code validation, duplicate/expired/429/403, offline hard-block |
| 4 | `S03` Agent Chat + `S09` Model Router | 2026-12-30 | done | Streaming cursor, Stop button, `aria-live="polite"`, `gpt-6.3-astra` + auto `ya-lite-free` fallback, offline queued bubble |
| 5 | `S04` Task Queue | 2026-12-30 | done | Pending/Active/Done/Failed filters, empty state, retry failed task, progress bars |
| 6 | `S05` Approval Sheet | 2026-12-30 | done | Pending, risk badge, verbatim mono payload, Approve Once / Reject, offline hard-block, zero "Allow Always" |
| 7 | `S07` Connectors + `S08` Settings | 2026-12-30 | done | Least-privilege scope selector, quota=0 & offline simulators, Sign Out |
