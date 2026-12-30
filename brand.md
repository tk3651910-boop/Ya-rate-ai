# Ya Rate AI — Brand Identity & Rebrand Sweep (`replica-brand`)

## 1. Identity, Bundle ID & Screening Checks
- **App Name:** **Ya Rate AI**
- **iOS Bundle ID:** `ai.yarate.mobile`
- **Android Package Name:** `ai.yarate.mobile`
- **URL Scheme:** `yarate://` (Universal Links: `https://yarate.app`)

| Check | Target | Status (2026-12-30) | Notes |
| --- | --- | --- | --- |
| US USPTO (Class 9 & 42) | `Ya Rate AI` | To run | Legal clearance required prior to commercial filing |
| EUIPO / WIPO Global Brand | `Ya Rate AI` | To run | Screen phonetic & visual overlap |
| Apple App Store Connect | `ai.yarate.mobile` | To run | Verify bundle ID & display name availability |
| Google Play Console | `ai.yarate.mobile` | To run | Verify package name uniqueness before first upload |
| Domains | `yarate.app`, `yarate.ai` | To run | Check registrar prior to purchase |
| Social handles | `@yarateai` | To run | X, Instagram, GitHub |

## 2. Contrast-Checked Palette (Dark Surface + Electric Cyan / Amber)
Verified via `contrast.py replica/design/tokens.json`: **21 pairs, 0 failing AA**.
- Background / Surface / Elevated: `#0A0E14` / `#121821` / `#1A222E`
- Electric Cyan Accent: `#22D3EE` (hover `#67E8F9`, on-accent `#07131A` — **10.40:1 AAA**)
- Amber Fallback / Warning: `#FBBF24` (on `#2B210B` — **9.49:1 AAA**)
- Input Border: `#687992` (**3.61:1 PASS** on elevated, **4.02:1 PASS** on surface)
- Distinct from Meta blue (`#0064E0` / `#0866FF` / `#0082FB` added to `brand.json` sweep).

## 3. App Icon & Splash Brief
- **Concept:** A clean rounded shield enclosing a minimal cyan checkmark-pulse — signaling proactive intelligence gated by human approval.
- **Icon deliverables:** `1024×1024` opaque PNG (iOS App Store, no alpha), adaptive foreground/background layers (Android Play), `192×192` & `512×512` maskable PWA icons, `16×16` SVG favicon.
- **Splash screen (`S01`):** Deep obsidian canvas (`#0A0E14`) with subtle radial cyan wash (`#0C2933`), centered geometric shield mark (`56×56dp`), `Ya Rate AI` wordmark (`#F2F6FA`), instant `EN` / `বাং` selector, zero intrusive animation delay.
- **Originality rule:** Zero shared shapes, color pairs, or letterform tricks with Meta or Muse marks.

## 4. Bilingual Voice Guide (English & Bengali)
**Three traits:**
1. **Clear, not robotic** — Show exact recipients, amounts, and model fallbacks plainly.
2. **Respectful, not pushy** — Never hide permissions or imply "Allow Always" consent.
3. **Honest, not hypey** — Keep Promo Display credits visually and verbally distinct from real Compute credits.

| Moment | English (Do) | Bengali (Do) | Don't Say |
| --- | --- | --- | --- |
| Primary CTA | `Approve Once` | `একবার অনুমোদন দিন` | `Always Allow` / `Trust AI` |
| Quota Fallback | `Switched to ya-lite-free (0 credits)` | `ya-lite-free চালু হয়েছে (০ ক্রেডিট)` | `Upgrade now or stop` |
| Redeem Success | `Added to Promo Ledger (non-cash)` | `প্রোমো লেজারে যোগ হয়েছে (নন-ক্যাশ)` | `You won free cash!` |
| Offline Block | `Offline: approvals paused safely` | `অফলাইন: অনুমোদন নিরাপদে স্থগিত` | `Something went wrong` |
| Rate Limit (429) | `Max 5 tries/min. Retry shortly.` | `মিনিটে সর্বোচ্চ ৫ বার। একটু পর চেষ্টা করুন।` | `Access denied` |
