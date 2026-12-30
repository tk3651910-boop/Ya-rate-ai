# Ya Rate AI — Native Component Specs & States (`replica-design`)

> **Original Assets Only:** Open-source icon family (`lucide-react-native` / MIT), open fonts (`Inter` + `Hind Siliguri` / `Noto Sans Bengali` + `JetBrains Mono`, SIL OFL), and custom geometric shield-pulse logo SVG. Zero copied icons, fonts, images, or brand colors.

## 1. Streaming Chat (`S03`)
- **Geometry:** Max bubble width 88%, horizontal padding `14px`, vertical `10px`, bottom composer pinned inside thumb zone with `min-height: 56px` + `padding-bottom: var(--safe-bottom)`.
- **Variants:** `user`, `agent`, `proactive-card`, `approval-inline`.
- **States:**
  - `idle` — crisp `surface` bubble with `border: 1px solid var(--border)`, model tag (`gpt-6.3-astra` in cyan or `ya-lite-free` in amber).
  - `streaming` — animated electric cyan cursor (`#22D3EE`, 2px bar, 700ms blink), stop button (`48×48px` tap target) in composer, subtle `surface-elevated` sheen.
  - `fallback` — inline amber pill (`#FBBF24` on `#2B210B`) noting auto-route reason (`quota` / `network`).
  - `offline-queued` — dashed `border-input` outline with clock icon (`Waiting for network`).
  - `error` — `danger-bg` bubble with `danger` text (`#F87171`) and single-tap **Retry** button.
- **A11y:** Live region (`accessibilityLiveRegion="polite"` / `aria-live="polite"`) announces completed reply, not individual tokens.

## 2. Approval Bottom-Sheet (`S05`)
- **Geometry:** Rounded top `24px`, grab handle `38×4px`, max height `86%`, sticky thumb-zone action bar (`Reject` left, `Approve Once` right, both `min-height: 48px`) above `--safe-bottom`.
- **Tokens:** `bg: var(--surface-elevated)`, `backdrop: rgba(0,0,0,0.68)`, `shadow: var(--shadow-sheet)`.
- **States:**
  - `pending` — risk badge (`MEDIUM`/`HIGH`/`CRITICAL`), verbatim monospace payload box (`JetBrains Mono`, `12px`), explicit notice: *One-time approval only — no "Allow Always"*.
  - `submitting` — `Approve Once` shows spinner + disabled double-tap lock (`idempotency_key`).
  - `approved` — green check badge (`#4ADE80` on `#0E291B`), auto-dismiss after 600ms with toast.
  - `rejected` — muted slate state, returns to `S03`/`S04` with zero external action.
  - `expired` — amber badge, primary button disabled (`Refresh Payload` replaces it).
  - `offline-blocked` — amber banner at top of sheet; **`Approve Once` hard-disabled** so no blind external write fires.
- **A11y:** `accessibilityViewIsModal={true}` / `role="dialog"`, focus trap, Escape/back-gesture closes without approving.

## 3. Redeem-Code Input (`S06`)
- **Geometry:** Full-width uppercase mono input (`min-height: 48px`, `border-input: #687992`), paired with `Redeem` CTA (`min-width: 104px`, `min-height: 48px`).
- **States:**
  - `default` — placeholder `BANGLA1B`, `autoCapitalize="characters"`, `autoCorrect={false}`.
  - `focus` — `border: var(--accent)` + `--glow-cyan` focus ring.
  - `validating` — inline spinner, input locked to prevent double submit.
  - `success` — `success-bg` border & text showing exact `BigInt`-formatted credit added to `promo_display` OR `compute` ledger.
  - `invalid / expired / duplicate` — `danger-bg` or `amber-bg` inline helper text with exact reason; clears zero balances.
  - `rate-limited (429)` — input + button disabled with live countdown (`Try again in 58s`).
  - `abuse-blocked (403)` — red security notice referencing device/IP velocity protection.
  - `offline` — read-only balances remain visible; redeem button disabled with offline pill.
- **A11y:** Input error linked via `aria-describedby` / `accessibilityHint`; contrast verified AA+ on dark surface.

## 4. Empty / Error / Offline Banners (`S02`–`S08`)
- **Empty State:** Centered outline icon (`lucide`, 40px, `text-muted`), 1-line title, 1-line helper, single primary action button (`48px` height). Never walls of text.
- **Error Banner:** `danger-bg` (`#2E1215`), `1px solid #5E2228`, `danger` text (`#F87171`), concise cause + **Retry** chip.
- **Offline Banner:** Sticky top strip below safe-area inset (`amber-bg: #2B210B`, `amber: #FBBF24`), clearly distinguishing queued chat drafts from hard-blocked Approvals & Wallet Redemptions.
- **Quota Fallback Banner:** `accent-bg` (`#0C2933`) or `amber-bg` with clickable `Router` chip opening `S09`.
