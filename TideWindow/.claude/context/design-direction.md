# Design Direction — TideWindow
> Authored by the design-direction skill at Phase 2.5 | 2026-08-11 | **RATIFY MODE**
> Satisfies FW-GATE-15 and PRD-G-14 (Premium Aesthetic Direction Locked).
> This document decides what the PRD leaves open. Where the PRD is explicit,
> the PRD wins and this records it.
>
> **Ratifies** `.claude/context/design-direction-prd.md` (PRD §0.5, written 2026-08-05).
> The PRD's direction is adopted almost entirely. Three of its supporting *claims*
> did not survive re-verification on 2026-08-11 — see the Decision Log. None of them
> break the direction; two of them make it more defensible than when it was written.

## Visual Thesis

**An instrument that shows its work, not a forecast that asks to be believed.**

Every number on screen carries where it came from. The app's job is to be checkable
against the official NOAA page and win — confident, not reassuring; legible at 04:30
on a dimmed screen, not attractive in a screenshot.

## Reference Set

| App | The specific device borrowed | Why it serves the emotional job |
|---|---|---|
| Windy.app | Single-scrub-drives-everything: one horizontal time scrubber updates every data layer at once, so the user builds one mental model of "time" instead of three. Spot Detail's scrubber moves tide height, wind, gust and cloud as one linked group. | The emotional job is "confident, not second-guessing". Three independently-scrubbed readouts force the user to do the join in their head — which is the exact task the product exists to remove. |
| Tides Near Me | Zero-chrome cold launch: answer the one question above the fold, with no secondary chrome competing on first paint. Windows renders its ranked list before any chrome materialises on scroll. | Decision in < 10 s from cold launch (KR1.2). Chrome on first paint spends the budget on navigation instead of the answer. |
| Tide Guide (2026 Apple Design Award, Visuals & Graphics) | Its **data density discipline** only: hour-by-hour forecast, water temperature and swell presented at full-screen scale without the reader having to decode a legend. We take the density, not the treatment. | Proves a marine app can carry a lot of numbers legibly. Persona 3 (Coastal Surveyor) needs density; the ADA confirms density is not the thing that makes an app feel cheap. |
| Apple Weather (system app) | Its provenance footer pattern: the data source is named in `.caption2` at the bottom of the scroll, present on every screen, never a modal. | AP-05 and R-4.2.1 both need attribution to be permanently reachable without interrupting the decision. Weather shows this can be ambient rather than legalistic. |
| ❌ **REJECTED — Fish & Tides** | Its Lock Screen **bite score**: a bare 0–100 numeral with no window bounds and no confidence marker. We ship a score to the Lock Screen too, and must not ship it this way. | A naked score on a Lock Screen is unfalsifiable — it cannot be checked, only believed, which is the precise opposite of the thesis. Our Lock Screen artifact always carries the window's time bounds and its confidence state. See Decision Log DL-02: this app is a much closer competitor than the PRD knew. |
| ❌ **REJECTED — Tide Guide's treatment** | The aquatic theme, the custom animations, and the palette that shifts to match the colour of the sky through the day. | It is genuinely well made and it won an award for it. It is still wrong here: a palette that changes with the time of day makes the same score render differently at 06:00 and 14:00, which trains the user to read mood instead of magnitude. Our palette is fixed; only the data moves. |
| ❌ **DO NOT COPY — Fishbrain** | The social catch-log layer: feed, photos, follower counts, species leaderboards. | The moment a decision instrument gains a feed it optimises for time-in-app, and the North Star is windows acted on, not sessions. No user-generated content ships in V1; the post-window feedback is private, one-tap, and never shown to another user. |
| ❌ **REJECTED approach for the category** | The hero coastal photograph behind translucent cards. | At 20% brightness before dawn — the actual usage condition — a photographic backdrop drops overlaid numerics below 4.5:1 in light regions and cannot be fixed without an opaque scrim, which defeats the photograph. It also implies editorial curation of conditions we do not curate. |

## Type & Density Decision

**Type scale**: System text styles only, `.largeTitle` → `.caption2`, with three named
deviations that still resolve to text styles so GATE 11 does not read them as violations:
SF Pro Display **Semibold** with `.tracking(-0.4)` at `.largeTitle` and `-0.2` at `.title2`
(0 below `.headline`); SF Pro Text **Regular** for body; and `.monospacedDigit()` mandatory
on every value that ticks or sits in a column. Semibold rather than Bold because an
instrument label should be unambiguous, not loud — Bold at `.largeTitle` blooms on the dark
base at low brightness. SF Pro Rounded is forbidden: it reads consumer-friendly, which
contradicts the thesis, and it cannot deliver tabular figures in the same call.

**Density**: **compact** — row **64pt**, section gap **24pt**.

> Note for reviewers: the skill's density table pairs "compact" with a 44pt row. The PRD
> specifies 64pt and the PRD wins, because this row is not a single line of text — it
> carries spot name, score bar, verdict label and time range, and must not truncate at
> AX1. The density here is **informational**, not vertical: compact means four facts per
> row and no section header bars, not thin rows. 64pt is a **minimum**
> (`.frame(minHeight: 64)`), never a fixed height, so Dynamic Type can grow it.

**Consequence for AppFonts.swift / AppTheme.swift** — what Phase 3 TASK_3.4 must generate:

- `AppTheme.rowHeight = 64` · `AppTheme.sectionGap = 24` · `Spacing` enum = 4/8/12/16/24/32
- `AppFonts`: `.largeTitle` +`tracking(-0.4)`, `.title2` +`tracking(-0.2)`, `.headline`
  Semibold, `.body` Regular, and a `numeric(_:)` helper that applies `.monospacedDigit()`
  so a bare numeral is inconvenient to write and the styled one is the path of least resistance
- `SurfaceTier` enum with exactly three cases (`.base` / `.raised` / `.floating`) plus
  `SurfaceTierModifier`, which must make the border+shadow combination **unrepresentable**
  rather than merely discouraged
- SF Symbols: one weight app-wide, `.medium`; the only sanctioned variation is `.fill`
  vs outline for active-vs-inactive, at the same weight
- `AppMotion.swift` is generated by `scripts/gen-motion-tokens.sh` from PRD §14, never by
  hand — damping 0.72–0.84, response 0.24–0.42, `AppSpring.success` deliberately at 0.85
- `AppColors.swift`: one Color Set per PRD §0.3 token, each with an Any/Dark appearance
  pair. **Single-accent constraint is structural**: `colorAccent` (amber) is the only
  accent hue app-wide. `colorSuccess` is restricted to system feedback (save confirmed,
  sync complete) and `colorWarning` to data-trust states (stale, offline, partial); both
  are **forbidden in any verdict or ranking context**. Two accent hues on one screen is a
  gate failure, so the verdict path must have no route to either colour.
- **GATE 8 exception list** (deliberately single-use, must survive TASK_6.1's extraction
  sweep — full rationale under §Signature Moment): `TideCurveCanvas` · `WindowBandShape`.
  Nothing else in the app claims an exception.
- **Xcode 26+ / iOS 26 SDK** pinned in `project.yml` at TASK_2.2, deployment target held
  at iOS 17.0, with Liquid Glass opted out on data surfaces — see DL-03.

## Signature Moment

**Screen/interaction**: **The Window Band** — the accent band under the tide curve on Spot
Detail that fills left-to-right in real time as the window runs, rendered with identical
geometry and identical fill in the Lock Screen Live Activity.

**What makes it memorable**: it is the user's own rule made visible — the band's left and
right edges are the thresholds *they* set, so recognising the band on the Lock Screen is
recognising their own judgement running, not an app's opinion arriving. It is the only lit
element on either surface.

**What it costs**:
- A **GATE 8 exception**, recorded here so TASK_6.1's "extract any repeated UI to a
  Component" sweep does not genericise it: `TideCurveCanvas` and `WindowBandShape` are
  single-use by construction and **must not** be merged into a generic chart or progress
  component. The Live Activity's band is the same shape type instantiated with the same
  geometry — that is deliberate duplication of *usage*, not a reuse violation.
- A frame budget: `Canvas` draw under 8 ms/frame at 288 six-minute points while scrubbing.
- `AppMotion.windowBandFill` is the app's only linear, non-interruptible, non-spring
  motion. It represents elapsed clock time; a spring here would misrepresent the clock.
- Under Reduce Motion it advances in discrete one-minute steps — it never simply stops,
  because the fill *is* the information.

**Everything else is deliberately unremarkable.** The restraint everywhere else is what
makes this land: no gradient under the curve, no imagery, no celebratory motion anywhere,
no second accent hue, no badge on any tab.

## Anti-Patterns

- **No traffic-light verdict.** GO / MARGINAL / SKIP is never carried by red/amber/green
  fills or chips. Verdict rides four non-colour channels: accent bar length (= score),
  typographic weight (GO at `.headline` Semibold, SKIP at `.subheadline` Regular in
  `colorTextSecondary`), rank position, and one SF Symbol. *(from: PRD AP-01; ~8% of the
  male shore-fishing population has red-green CVD, and bar length also communicates how
  far from GO a window is, which a chip cannot)*
- **No surface carries both a border and a shadow.** Tier 1 gets the hairline; Tier 2 gets
  the shadow or blur; never both, in either appearance. Enforced by `SurfaceTierModifier`,
  not by review. *(from: PRD AP-02 + HIG-02's elevated-dark model — doubling the separation
  cue makes every card read as a modal)*
- **No photographic, gradient or illustrated background behind any data surface**, and no
  gradient fill under the tide curve. The only filled region on the chart is the accent
  band. *(from: PRD AP-03 — a filled gradient under a tide curve implies water volume,
  which is not what the curve measures; it measures height above a datum)*
- **No celebratory motion, ever.** No confetti, no bouncing checkmark, no streak, no
  milestone counter. `AppMotion.confettiBurst` is deleted and must not return. Arming a
  window records a preference; it does not achieve anything. *(from: PRD AP-04 — everything
  this app emits is a forecast, and celebrating an unverified prediction is a trust
  violation dressed as delight)*
- **No numeral reaches the screen except through `MeasurementText`**, which binds value +
  unit + datum + observation time into one accessibility element. A bare "1.2" anywhere is
  a P0 defect, not a polish item. *(from: PRD AP-05 — a height without MLLW attached is not
  a NOAA number, it is a number; this is what makes the app survive being checked)*
- **No notification the user did not arm.** Exactly one category exists, `WINDOW_LEAD`,
  scheduled only at arm time. No "you haven't opened TideWindow in 5 days", no upsell copy
  in any alert. *(from: PRD AP-06 — one unrequested alert permanently reclassifies this
  app's alerts as noise, and the user is being asked to trust one enough to drive 40 minutes)*
- **No proportional digits on any value that ticks or sits in a column.** *(from: PRD AP-07
  — without it the Live Activity countdown and the scrub readout jitter horizontally once
  per second, which is visible at a glance on the Lock Screen)*
- **NEW — No Liquid Glass on a data surface.** Building with the iOS 26 SDK (mandatory for
  App Store upload from 2026-04-28) applies Liquid Glass to native components *by default
  unless the developer opts out*. Opt out on the ranked list, the tide curve, spot rows and
  window cards; permit the system treatment only on Tier 2 chrome — nav bar, tab bar,
  sheets. *(from: DL-03 — a translucent, refractive material behind live numerals reintroduces
  the exact contrast failure that got the hero-photograph approach rejected, and it makes
  the same score render differently depending on what is behind it)*
- **NEW — No time-of-day or condition-responsive palette.** The palette is fixed in each
  appearance; only the data moves. No sky-matching tint, no dawn/dusk gradient, no colour
  that varies with the forecast. *(from: DL-02 — this is Tide Guide's award-winning device
  and adopting it would train the user to read mood instead of magnitude)*
- **NEW — No score leaves the app naked.** Any surface outside the app — Live Activity,
  widget, notification — that shows a score must also carry the window's time bounds and
  its confidence state (`.full` / `.tideOnly` / `.stale`). A score with no bounds cannot be
  checked, only believed. *(from: the thesis, and the Fish & Tides rejection above)*

## HIG Anchors

| Topic | URL | The rule taken |
|---|---|---|
| Live Activities — duration | https://developer.apple.com/design/human-interface-guidelines/live-activities | Don't offer a Live Activity for a task exceeding **eight hours**, and end it immediately once the task completes or the event ends. → produces R-3.1.2 (8-hour cap, forced end) and E03-F01 AC03. Corroborated 2026-08-11; see verification note below. |
| Live Activities — interactivity | https://developer.apple.com/news/?id=qpqf1gru | Verbatim: Lock Screen and Dynamic Island presentations "don't support interactive buttons or other controls… you should avoid displaying anything in your UI that resembles a button", and "all interaction with a Live Activity results in opening your app". Also: the Dynamic Island "is most immersive when you don't provide background color or imagery". → produces E03-F01 AC11 and the `tidewindow://window/{id}` deep-link contract. **Directly fetched and quoted.** |
| Dark Mode — elevation | https://developer.apple.com/design/human-interface-guidelines/dark-mode | Dark Mode uses two background sets, **base and elevated**: base is dimmer and recedes, elevated is brighter and advances. Drop shadows are less effective in Dark Mode, so the system uses lighter colours for elevated content. → produces the elevated-dark decision, the three-tier `SurfaceTier` model, and anti-pattern 2. Corroborated 2026-08-11; see note. |
| SDK floor — platform contract | https://developer.apple.com/news/?id=ueeok6yw | From **2026-04-28**, iOS apps uploaded to App Store Connect must be built with the **iOS 26 SDK or later** (so Xcode 26+). Building against it does not raise the deployment target — iOS 17.0 minimum survives — but native components adopt Liquid Glass by default unless opted out. → produces DL-03 and the Liquid Glass anti-pattern. |

> **Verification honesty — read this before signing off PRD-G-14.** The PRD (§0.5.8) flagged
> that its three anchors were taken from search-result extracts on 2026-08-05, not full page
> fetches, and required re-verification. On 2026-08-11 I re-attempted all three. Apple's HIG
> pages render client-side, so `WebFetch` returns the page title and no body — the same wall
> the PRD hit. Result: the **interactivity** anchor is now upgraded to *directly fetched with
> exact quotes* (the developer-news page is static), and the **duration** and **dark mode**
> anchors remain *corroborated by multiple independent secondary sources* carrying
> near-verbatim wording, not read from the live page. That is better than the PRD had and
> still short of what it asked for. **Remaining human action before G-14 signs off:** open
> those two pages in the Developer app or a browser and confirm the wording. Do not mark
> G-14 green on this document alone.

## Decision Log

> Appended to during the build whenever a UI decision is made that the PRD does not answer.
> Each entry: date · screen · decision · which section above justified it.

| # | Date | Scope | Decision / Finding |
|---|---|---|---|
| DL-01 | 2026-08-11 | Whole app | **The PRD's direction is ratified essentially unchanged.** Register (clinical-precise), direction (clinical-precision), signature moment (the Window Band), density (compact, 64/24), the seven anti-patterns and the single-accent constraint are all adopted as written. This document adds the framework consequences (TASK_3.4 token list, the GATE 8 exception) and three new anti-patterns. |
| DL-02 | 2026-08-11 | Positioning → Reference Set, Signature Moment | **DISAGREEMENT with PRD §6.1 Market Trend 1 and §1.3.** The PRD claims "no incumbent in this category ships [a Live Activity] — a closing window". That is no longer true. **Fish & Tides** ships a Live Activity carrying a 0–100 **bite score** on the Lock Screen and Dynamic Island, plus widgets and tide windows from station data — at **$4.99/month or $39.99/year, identical to our pricing**. **TidesPro** and **Tide Guide** also ship Live Activities. Consequence for design, not just marketing: the Lock Screen is no longer a differentiating *surface*, so the Window Band must differentiate as an *artifact* — bounded, provenanced, and derived from the user's own thresholds. The one thing Fish & Tides does not appear to offer is user-authored rules, which is exactly what PRD §6.3 already names as the UVP ("the rule set is the product"). **The positioning survives; the "we're first to the Lock Screen" argument does not.** PRD §6.2 should gain a Fish & Tides row before Requirements Lock. |
| DL-03 | 2026-08-11 | Platform contract → Anti-Patterns, Phase 2 scaffold | **New constraint the PRD predates.** From 2026-04-28 every App Store upload must be built with the iOS 26 SDK / Xcode 26; TideWindow submits 2026-10-09, well after. Apps built against that SDK get **Liquid Glass on native components by default unless opted out**. The PRD's §0.5.6 Tier 2 spec (`.ultraThinMaterial` + shadow) predates this and never contemplated it. Decision: **build with the iOS 26 SDK, keep the iOS 17.0 deployment target** (confirmed compatible), accept the system Liquid Glass treatment on chrome only — nav bar, tab bar, sheets — and **opt out on every data surface**. Phase 2 TASK_2.1/2.2 must pin Xcode 26+ in `project.yml`; Phase 6 must verify both appearances with the treatment active. |
| DL-04 | 2026-08-11 | Reference Set | **The category's aesthetic bar moved, and it moved away from us.** Tide Guide won the 2026 Apple Design Award for Visuals & Graphics (finalist for Interaction too) with Liquid Glass, an aquatic theme, custom animations and a palette that matches the sky. Clinical-precision is therefore a **deliberate counter-position**, no longer a default in an undifferentiated field. This strengthens the direction but changes its rationale: we are not "the only one who bothered", we are "the instrument in a category that just rewarded atmosphere". Every generic screen we ship now reads as worse by comparison, not merely plain — which raises the stakes on FW-GATE-18 at Phase 6.8. |
| DL-05 | 2026-08-11 | Type & Density | The skill's density table pairs "compact" with a 44pt row; the PRD says 64pt. PRD wins — the row carries four facts and must not truncate at AX1. Recorded so a later reviewer does not "correct" it to 44. Expressed as `minHeight`, never a fixed frame. |
