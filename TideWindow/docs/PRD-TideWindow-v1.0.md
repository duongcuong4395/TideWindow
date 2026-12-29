# iOS PRD ULTIMATE v6.3

## iOS PRODUCT REQUIREMENTS DOCUMENT

### TideWindow

Ultimate Template v6.3 · Senior PO Edition
28 Sections · 14 Quality Gates · Production-Ready · AI-Executable · Zero-Ambiguity

| Field | Value |
|---|---|
| App Name | TideWindow (10 chars) |
| Bundle ID | com.tidewindow.ios |
| Platform | iOS 17+ (primary) │ iOS 18+ (preferred) |
| Version | v1.0 — DRAFT |
| Created | 05/08/2026 |
| Updated | 05/08/2026 |
| Product Owner | [PO Name — assign before Phase 0 exit] |
| Status | 🟡 Draft |

*This document is an internal asset — Do not distribute until approved*

---

## Section 0 — DOCUMENT INDEX

> Read this section first. Table 0.1 bridges old section numbers hardcoded in the Claude Code framework's rule/command files to where that content actually lives in this PRD (v6.3). Table 0.2 is a general content locator. Do NOT look up sections by number blindly without checking 0.1 first.

### 0.1 Section Number Remapping

| Framework reference says... | Actually located at... | Status |
|---|---|---|
| "PRD Section 3-4" — Domain Rules + Data Models | Section 9 (Domain Model) + Section 10 (Data Model) | Renumbered |
| "PRD Section 5" — Feature description | Section 11 (Functional Requirements) | Renumbered |
| "PRD Section 7" — Non-Functional Requirements / Performance | Section 20.1 (Performance) | Renumbered |
| "PRD Section 12" — Reusable Components | Section 13 (Reusable Component Catalog) | Renumbered |
| "PRD Section 13" — Animation & Emotion Contract | Section 14 (Motion Language & Emotion Contract) | Renumbered |
| "PRD Section 14" — Security Contract | Section 20.2–20.4 (Security & Privacy, within NFRs) | Renumbered |
| "PRD Section 15" — UX Psychology, JTBD, Cognitive Load | Section 5 (User Research & UX Psychology) | Renumbered |
| "PRD Section 16" — Interaction Choreography | Section 16 (Interaction Choreography) | MATCH — no change |
| "PRD Section 17" — Native iOS Integration | Section 17 (Native iOS Integration) | MATCH — no change |

### 0.2 Content Locator Index

| Content Item | Located in Section | Note |
|---|---|---|
| App Name and Bundle ID | Section 4 — App Overview (first rows) | Clear |
| Tech Stack (Swift version, arch, IAP, offline) | Section 8 — Tech Stack (full table) | Clear |
| Color Palette (primary, secondary, bg, accent) | Section 0.3 of this document | Clear |
| Premium Aesthetic Direction (register, benchmarks, anti-patterns) | Section 0.5 of this document | Clear |
| Data Models (entities, fields, relationships) | Section 9.1 (conceptual) + Section 10 (@Model code blocks) | Double-spec |
| Domain Rules (window derivation, scoring formula, ranking) | Section 9.3 — Domain Rules (6-component format) | Clear |
| Features (ID, name, priority, milestone) | Section 11 — Functional Requirements (EPIC/Feature format) | Clear |
| Acceptance Criteria per feature | Section 11 — AC1–AC12 per P0 feature (12 mandatory edge cases) | Clear |
| Animation and Emotion Contract | Section 14 — Motion Language and Emotion Contract | Clear |
| Reusable Components and Service Protocols | Section 13.1 Components + Section 13.2 Service Protocols | Clear |
| Security Contract (PII, Keychain, network) | Section 20.2 + Section 20.3 | Clear |
| Third-party API terms of service obligations | Section 20.3 (Network Security) + Section 24.3 (Constraints) | Clear |
| NFRs (performance targets, crash rate) | Section 20.1 — Performance (device model + measurement tool) | Clear |
| UX Psychology and JTBD | Section 5.2 JTBD Canvas + Section 5.4 Cognitive Load Budget | Clear |
| Milestones and Timeline | Section 23.1 Milestones (10 Phases) + Section 23.3 Roadmap | Clear |
| AppRoute enum | Section 12.1 — AppRoute Enum (ready code block) | Code-ready |
| AppError taxonomy (exact copy strings) | Section 9.4 — Error Taxonomy | Code-ready |
| KeychainKey enum | Section 10.2 — KeychainKey Enum (ready code block) | Code-ready |
| Analytics events | Section 21.1 — Event Taxonomy | Code-ready |
| Privacy Manifest items | Section 20.4 — Privacy Manifest | Code-ready |

### 0.3 Color Palette (for AppColors.swift)

> 6-character hex codes, NO #. Every hex below traces to the colour-mood rationale in Section 0.5.3 — see the "Traces to" column. Verify contrast ratio ≥ 4.5:1 (WCAG AA) between colorTextPrimary and colorBackground. Tool: Xcode Accessibility Inspector.

| Token Name | Light Mode (hex) | Dark Mode (hex) | Usage | Traces to 0.5.3 |
|---|---|---|---|---|
| colorPrimary | 0B5C7A | 4FC3E8 | Tide curve stroke, water-level values, NavigationBar tint, links | Primary hue family: marine cyan-blue = the water itself |
| colorSecondary | 14708C | 6ABBD6 | Station chips, datum labels, secondary curve fills, segmented control | Same hue family, one step desaturated — hierarchy without a second hue |
| colorBackground | DFF0F6 | 061722 | Screen background — Tier 0 (base) | Cool-neutral, blue-shifted grey; dark base is the "recede" tier per HIG base/elevated |
| colorSurface | FFFFFF | 0D2939 | Spot rows, window cards, grouped content — Tier 1 (elevated) | Elevated-dark: hierarchy carried by background lightness, not shadow |
| colorAccent | C25E00 | FFA94D | THE single accent. GO verdict bar, primary CTA, armed-window marker | Burnt amber = the only warm hue in a cold palette; reserved for "act on this" |
| colorOnAccent | 101619 | 101619 | Label on the accent fill (primary CTA) | DARK in BOTH appearances, deliberately. colorAccent inverts light-to-dark, so a label following the appearance measures 1.75:1 on the dark-mode amber — below AA for large text, on the purchase button. Added 2026-08-14 after computing the pair by hand. |
| colorOnPrimary | FFFFFF | 101619 | Label on the primary fill (Arm button) | Follows the fill: white on the deep blue of light mode, dark on the light blue of dark mode. colorOnAccent measured 2.46:1 there in light mode (G34) |
| colorSuccess | 2E7D32 | 66BB6A | System feedback ONLY (save confirmed, sync complete) — never a verdict | Deliberately excluded from the verdict language (see anti-pattern AP-01) |
| colorWarning | 855700 | E0B341 | Stale-data banner, partial-score badge, offline banner | Reserved for data-trust states only |
| colorTextPrimary | 0A2430 | F0F8FB | Body text, headlines, all numeric readouts (.label) | Near-black/near-white; maximum legibility for numbers read in low light |
| colorTextSecondary | 42606E | A3BECB | Units, datums, timestamps, captions (.secondaryLabel) | Cool-neutral grey; every number's unit sits here, one tier down |
| colorBorder | B3D3DF | 1E4B62 | Tier 1 hairline, dividers, input borders | The hairline IS the Tier 1 separator — Tier 1 never gets a shadow (AP-02) |
| colorSkeleton | BFDDE8 | 1B4257 | SkeletonView shimmer base (tide-baseline skeleton) | One step off colorSurface so the skeleton reads as "not yet data" |
| colorAccentFill | F0922F | FFA94D | The accent where it is an area: CTA fill, Window Band | Same amber; the text-safe light value turns brown as a large area on blue |
| colorDeep | 0A3B54 | 0B3A53 | Title bar, best-window card, onboarding, toast, widget | Deep water. Dark in both appearances and always carries the dark inks |
| colorMid | 86C5DA | 1C6282 | Water below half tide, wave crests, gauge fill | A chart's middle depth tint |
| colorShallow | B5DEEB | 124A64 | Water above half tide, icon discs | A chart's shallow depth tint |
| colorSand | F6EBD0 | 3A3424 | What is ashore: the "Getting there" card | A chart's buff for land |
| colorGlass | F0F8FB | F0F8FB | Bar buttons and gauge glass on deep water | Near-white in both appearances |
| colorOverlay | 000000, opacity 0.4 | 000000, opacity 0.6 | Sheet scrim | — |

> Once filled in, this section is the single source of truth for generating AppColors.swift. Each token = 1 Color Set in Assets.xcassets/Colors/.
>
> Contrast: `scripts/contrast-check.sh` computes the main pairs from this table, and `AntiPatternTests` measures the shipped colour sets on every water and on sand.

### 0.4 Project Configuration

| Config Item | Value |
|---|---|
| PRD Template Version | iOS PRD Ultimate v6.3 |
| Swift Version Target | Swift 6.2 (strict concurrency, complete checking) |
| Minimum iOS Deployment | iOS 17.0 — ActivityKit Lock Screen + SwiftData + Observation all require 17.0; Live Activity `.staleDate` and `alertConfiguration` paths gated to 17.0 APIs only |
| Architecture | MVVM + Clean Architecture (Domain / Data / Feature / UI) |
| Total Quality Gates | 14 gates total (G-01 to G-14, all defined in this document; G-14 audits Section 0.5) |
| MCP Servers Active | Filesystem / GitHub — no Figma file exists for V1 (design is spec-driven from Section 0.5 + Section 15) |

### 0.5 Premium Aesthetic Direction (Phase 2M — MANDATORY, never omitted)

> **Changed 2026-12-29, on the owner's request: the look is a nautical chart.** The owner found the white and black screens monotonous and out of place for a sea app. Where this section or a later one disagrees with this note, the note wins:
> - Zero decorative imagery (0.5.1) → flat waves are allowed under the title bar, on the best-window card, in empty states and in onboarding. Still no photographs.
> - Neutral grey surfaces (0.5.3) → chart colours: pale water behind, deep water for the title bar, sand for what is ashore.
> - AP-03, "the only filled region on the chart is the accent band" → the water under the curve is filled in two flat depth tints. Still no gradients. The band stays amber, and is the only warm colour on the chart.
> - Curve stroke 1.5pt → 2.5pt. Tier 0/1 hexes → Section 0.3.
> - Unchanged: AP-01, AP-02 and AP-04 to AP-07.

> **Gate G-14 is audited against THIS section.** Every row is a concrete spec — a named token, a hex, a weight, a pt value.

#### 0.5.1 Emotional register & direction

| Field | Value |
|---|---|
| App category | Weather (primary) / Navigation & Marine (secondary) — a decision instrument for weather-dependent field work |
| Emotional register | clinical-precise |
| Why this register | The Emotional Job (Section 5.2) is "so I feel confident I'm not wasting a 40-minute drive" — confidence here comes from an instrument that shows its provenance (station ID, datum, observation timestamp, model run), not from reassurance. A warm-approachable or playful register would actively undermine the one thing the user is buying: the sense that these numbers are the real NOAA numbers, unretouched. |
| Visual identity direction (choose exactly ONE) | **Clinical-precision** — instrument-panel layout, elevated-dark surface tiers, monospaced numerics, single accent, zero decorative imagery |
| Why this direction fits the persona | The Window Chaser makes this decision 3–5 times a week, at 04:30 or 21:00, one-handed, often in a car with the screen dimmed. Clinical-precision means the ranked verdict is legible in under two seconds at low brightness, and every number carries its unit and datum inline so the user never has to remember whether the app is showing MLLW feet or MSL metres. |
| The ONE signature moment | **The Window Band.** On the Spot Detail tide curve, the qualifying window is drawn as a lit accent band under the curve that fills left-to-right in real time as the window runs — and the identical band, same geometry, same fill, is the Lock Screen Live Activity. Recognising your own app on the Lock Screen without reading a word is the moment. **What recedes to make room:** no catch log, no photos, no streaks, no badges, no celebratory motion anywhere in the app (see AP-04), and the tide curve itself is drawn in a single 1.5pt stroke with no gradient fill so the band is the only lit element on screen. |

#### 0.5.2 Benchmarks — including what we deliberately will NOT copy

| App | What to learn from it (specific device, not "it's nice") | Currently verified |
|---|---|---|
| Windy (Windy.app) | Single-scrub-drives-everything: one horizontal time scrubber updates every data layer simultaneously, so the user builds one mental model of "time" instead of three. We borrow this exactly — the Spot Detail scrubber moves tide height, wind, gust and cloud readouts as one linked group. | 2026-08-05 — from prior product knowledge; App Store listing not re-fetched in this pass |
| Tides Near Me | Zero-chrome cold launch: the app answers its one question above the fold with no tab bar competing for attention on first paint. We borrow the discipline (Windows tab renders its ranked list before any secondary chrome materialises on scroll). | 2026-08-05 — from prior product knowledge; App Store listing not re-fetched in this pass |
| Fishbrain — **DO NOT COPY** | The social catch-log layer: feed, photos, follower counts, species leaderboards. We deliberately avoid every social and vanity surface. The moment a decision instrument gains a feed it optimises for time-in-app, and our North Star is windows acted on, not sessions. Concretely: no user-generated content of any kind ships in V1, and the post-window feedback in E02-F02 is private, one-tap, and never displayed to another user. | 2026-08-05 — from prior product knowledge; App Store listing not re-fetched in this pass |
| Rejected approach for this category | **The hero coastal photograph behind translucent glass cards.** Near-universal in tide/surf/fishing apps. Wrong here for two measurable reasons: (1) at 20% screen brightness before dawn — the actual usage condition — a photographic backdrop drops the effective contrast of overlaid numerics below 4.5:1 in the light regions and cannot be fixed without an opaque scrim, which defeats the photograph; (2) it implies editorial curation of conditions we do not curate, which is exactly the trust claim we must not make. | — |

#### 0.5.3 Colour mood — the rationale Section 0.3's hexes must trace back to

| Field | Value |
|---|---|
| Primary hue family + reasoning | Marine cyan-blue (Light 0B5C7A / Dark 4FC3E8). Blue is the water, and it is the hue every reader of a nautical chart already reads as "depth/water level" — using it for the tide curve and every water-level numeral means the curve needs no legend. Cyan-shifted rather than navy so it survives the dark base at 20% brightness. |
| Accent strategy | Burnt amber (Light C25E00 / Dark FFA94D). Marks exactly one thing: **actionability**. GO-verdict score bars, the primary CTA on any screen, and the armed-window marker on the curve. It is the only warm hue in the palette, so anything amber is by definition "the thing to act on". Contrast to Primary is hue-opposed (≈180° apart), not lightness-opposed, so it separates cleanly for protanopic and deuteranopic users where a red/green pairing would not. |
| Neutral temperature | **Cool-neutral** (blue-shifted greys: 0B1116 / 151D23 / 9AA9B2). Warm greys next to a cyan curve read as a colour cast and make the curve look tinted; cool greys let the single amber accent register as genuinely warm. |
| Dark Mode strategy | **Elevated-dark surface tiers** — NOT true-black OLED. Reason, with a HIG anchor (0.5.8, HIG-02): in Dark Mode drop shadows are ineffective and the system conveys elevation with lighter background values instead. Our core screen is a ranked list of cards where "this card is above the background" is load-bearing information, so elevation must be carried by background lightness. Tier 0 = 0B1116, Tier 1 = 151D23, Tier 2 (sheets) = system elevated material. True-black would collapse Tier 0 and Tier 1 into each other and force us to add borders everywhere, which conflicts with AP-02. |
| Single-accent constraint? | **Yes — exactly one accent hue app-wide (amber).** colorSuccess and colorWarning exist but are restricted to system-feedback and data-trust states respectively (save confirmed / stale data / offline) and are FORBIDDEN in any verdict or ranking context. A screen showing two accent hues is a G-14 failure. |

#### 0.5.4 Typography & iconography (feeds Section 15.3)

| Field | Value |
|---|---|
| Heading font + weight + tracking | SF Pro Display · **Semibold** · tracking **tight** (−0.4pt at .largeTitle via `.tracking(-0.4)`). Semibold not Bold: an instrument label should be unambiguous, not loud, and Bold at .largeTitle on the dark base blooms at low brightness. Tight tracking keeps station names and spot names on one line at .headline before truncation. |
| Body font + weight | SF Pro Text · **Regular**. Body carries rationale strings ("Falling tide, gust 9 kt from NW") that are read once and scanned thereafter; Medium body next to Semibold headings flattens hierarchy to a single perceived weight. |
| Numeric / data-heavy screens | **SF Pro Text with `.monospacedDigit()`** applied to every value that updates live or sits in a vertical column: tide heights, times, wind/gust speeds, cloud %, scores, countdowns. NOT SF Pro Rounded — rounded reads as friendly/consumer and contradicts clinical-precision, and it is not available with tabular figures in the same call. Monospaced digits are non-negotiable because the Live Activity countdown and the scrubber readout both tick once per second; proportional digits make the whole row shift horizontally on every tick (see AP-07). |
| Type scale | Named Dynamic Type TextStyles ONLY: `.largeTitle` (Windows tab header), `.title2` (spot name on detail), `.headline` (spot name in row, verdict label), `.body` (rationale strings), `.callout` (numeric readouts in cards), `.subheadline` (window time range), `.footnote` (units, datum, station ID), `.caption` (observation timestamp), `.caption2` (attribution line). Fixed pt font values are FORBIDDEN anywhere in the codebase. |
| SF Symbols weight (ONE value app-wide) | **`.medium`** — matches SF Pro Text Regular body optically without needing per-icon tuning. Exceptions permitted ONLY for active-vs-inactive state (tab bar selected uses the `.fill` variant at the same `.medium` weight, never a heavier weight). |
| Filled vs outline rule | Filled = active / selected / armed (selected tab, armed window marker, saved spot). Outline = inactive / available / unsaved. |
| Custom icon set needed? | **No.** SF Symbols covers the full V1 vocabulary: `water.waves`, `arrow.up.right`/`arrow.down.right` (flood/ebb), `wind`, `cloud.fill`, `mappin.and.ellipse`, `parkingsign`, `ferry`, `figure.walk`, `bolt.horizontal` (armed), `chart.xyaxis.line`. A custom set would add binary size and a second line-weight system for zero information gain. |

#### 0.5.5 Motion personality → the Section 14 tokens it DERIVES

| Field | Value |
|---|---|
| Motion personality | **Snappy & confident (lower damping, shorter response).** An instrument acknowledges input immediately and settles without overshoot. Overshoot on a numeric readout reads as the number being uncertain. |
| Consequence for AppSpring damping | dampingFraction range **0.72–0.84**, with `AppSpring.button` at the low end (0.72, fastest acknowledgement) and `AppSpring.modal` at the high end (0.84, largest moving mass). **`AppSpring.success` is 0.85 — deliberately ABOVE the range and far above the 0.5 reference baseline**, because a visible celebratory bounce on a saved rule or an armed window would contradict clinical-precise: nothing has been achieved, a preference has been recorded. Response values compress to 0.24–0.42 (baseline 0.3–0.5). |
| Consequence for AppDuration | `AppDuration.fast` shifts 0.20s → **0.18s** and `AppDuration.standard` 0.30s → **0.26s**: the ranked list re-sorts on every refresh and at 0.30s the re-sort reads as a slow shuffle rather than an instrument updating. `instant` (0.10s), `deliberate` (0.40s, down from 0.45s) and `skeleton` (1.6s) are unchanged from baseline — `deliberate` is used only in onboarding, where the compressed value would undercut comprehension. |
| Which preset carries the signature moment | **`AppMotion.windowBandFill`** — the accent band's left-to-right fill on the Spot Detail curve and in the Live Activity. It is the only linear, non-spring, non-interruptible motion in the app, because it represents real elapsed time, not a UI state change: a spring here would misrepresent the clock. |

#### 0.5.6 Premium signal checklist

| # | Signal | Concrete spec |
|---|---|---|
| 1 | Depth & elevation | Exactly three tiers, named in code as `SurfaceTier`. **Tier 0** (`colorBackground`) — flat, no shadow, no border. **Tier 1** (`colorSurface`, spot rows and window cards) — flat fill + 1pt `colorBorder` hairline, radius 12pt, **no shadow ever**. **Tier 2** (sheets, context-menu previews, Live Activity container) — `.ultraThinMaterial` + shadow(radius: 16, y: 4, opacity 0.25). Tier 2 is the ONLY tier carrying blur or shadow. |
| 2 | Purposeful micro-interaction | Exactly five, each named with its screen and trigger: **(a)** Spot Detail curve scrub — the readout row tracks the finger and fires `impact(.light)` at each crossing of a whole hour boundary, so the user can count hours without looking up. **(b)** Window band fill crossing "now" on Spot Detail — `AppMotion.windowBandFill`, no haptic. **(c)** Rule Editor live preview — changing any threshold re-animates the affected spot's score bar length with `AppMotion.verdictReveal` inside the editor, so the user sees the consequence before saving. **(d)** Pull-to-refresh completion on Windows — the timestamp row crossfades at `AppDuration.fast` and the checkmark draws; no spinner at any point. **(e)** Long-press a spot row — context menu preview shows the next three windows inline as three score bars, `AppSpring.card`. |
| 3 | Empty / loading state designed for THIS app | Loading: `TideSkeletonView` — a flat 1.5pt horizontal baseline stroke in `colorSkeleton` spanning the card, which resolves into the real tide curve when data lands. It is literally the curve at zero amplitude, so the shape of the screen never changes between skeleton and content. Empty (no spots): a `mappin.and.ellipse` outline at 44pt in `colorTextSecondary`, headline "No spots yet", body "Add the water you actually fish. TideWindow scores it against your rules.", CTA "Add a Spot". Empty (spots saved, no qualifying window in horizon): headline "Nothing in range", body "No window in the next 7 days clears your rules for these spots.", CTA "Loosen a rule". |
| 4 | Whitespace rhythm | 4pt base grid, scale **4 / 8 / 12 / 16 / 24 / 32pt** (`enum Spacing`). Density = **compact**: `rowHeight` **64pt** (spot row: name + verdict bar + time range fits at .headline/.subheadline without truncation at AX1), `sectionGap` **24pt**. Card internal padding 16pt; gap between a numeral and its unit label 4pt; gap between stacked numeral rows 12pt. |
| 5 | Content-first chrome | Navigation bar `.inline` on every screen with `.toolbarBackground(.hidden, for: .navigationBar)` at scroll offset 0, materialising to `.thinMaterial` once offset > 8pt — so the ranked list owns the first paint. Tab bar: 3 tabs, `.medium` symbols, no badges anywhere in V1 (a badge on a decision tool manufactures urgency the data does not support). No section headers in the Windows list; the day boundary is a 24pt gap and a `.footnote` date in `colorTextSecondary`, not a filled header bar. |

#### 0.5.7 Anti-patterns — what this app must NOT do

| # | Prohibition | Why it's wrong for THIS app |
|---|---|---|
| AP-01 | **No traffic-light verdict chips.** GO / MARGINAL / SKIP is NEVER conveyed by red/amber/green fills or chips. Verdict is carried by four non-colour channels: accent bar length (= score), typographic weight (GO at `.headline` Semibold, SKIP at `.subheadline` Regular in `colorTextSecondary`), position in the ranked list, and one SF Symbol. | A three-colour verdict is unreadable for the ~8% of the male user base with red-green colour vision deficiency — a population heavily represented in shore fishing — and it burns the single-accent constraint on the app's most-viewed element. Encoding score as bar length also communicates *how far* from GO a window is, which a chip cannot. |
| AP-02 | **No surface carries both a border and a shadow.** Tier 1 gets the hairline; Tier 2 gets the shadow/blur; never both, on any element, in either appearance. | Doubling the separation cue makes every card look like a modal and destroys the three-tier hierarchy the elevated-dark strategy depends on. |
| AP-03 | **No photographic, gradient, or illustrated background behind any data surface.** The tide curve is drawn on flat `colorBackground`. Gradient fills under the curve are forbidden; the only filled region on the chart is the accent window band. | See the rejected approach in 0.5.2. Additionally, a filled gradient under a tide curve visually implies water volume, which is not what the curve measures — it measures height above a datum. |
| AP-04 | **No celebratory motion, ever.** No confetti, no bouncing checkmarks, no streaks, no milestone counters, no "you've scored 100 windows!" moment. `AppMotion.confettiBurst` is deleted from Section 14.3 and must not be reintroduced. | Everything this app produces is a *forecast*. Celebrating a prediction we have not verified is a trust violation dressed as delight, and it is the exact mechanism by which this category's incumbents drifted from tools into engagement products. |
| AP-05 | **No numeral ships without its unit, its datum where applicable, and its observation or model timestamp reachable in the same accessibility element.** A bare "1.2" on any surface is a P0 bug, not a polish item. | The entire premium claim is "these are the real NOAA numbers". A height without MLLW attached is not a real NOAA number; it is a number. This is also what makes the app defensible against a user who checks it against the official tide table. |
| AP-06 | **No engagement notification of any kind.** Push fires only for a window the user explicitly armed, and only at the lead time they chose. No "you haven't opened TideWindow in 5 days", no "new conditions at your spots", no re-engagement campaign, no notification containing marketing or upsell copy. | The user is being asked to trust an alert enough to drive 40 minutes on it. One notification they did not ask for permanently reclassifies the app's alerts as noise, and the D7 gain is not worth the alert channel. |
| AP-07 | **No proportional digits on any value that updates live or sits in a column.** `.monospacedDigit()` is mandatory on countdowns, scrubber readouts, score numerals, and every column of heights or speeds. | Without it the Live Activity countdown and the scrub readout jitter horizontally once per second, which is the single most common tell of an amateur instrument UI and is visible at a glance on the Lock Screen. |

#### 0.5.8 HIG anchors

| HIG page | The RULE taken from it | Fetched |
|---|---|---|
| HIG-01 — developer.apple.com/design/human-interface-guidelines/live-activities | Live Activities are for tasks and events with a defined beginning and end; a Live Activity must not be offered for a task exceeding eight hours, and must be ended immediately once the event ends. → Directly produces domain rule R-3.1.2 (8-hour cap and forced end at window end) and AC E03-F01-AC03 (BOUNDARY). | 2026-08-05 (via search result summary of the HIG Live Activities page; page body not fetched directly) |
| HIG-02 — developer.apple.com/design/human-interface-guidelines/dark-mode | Dark Mode uses two background sets, base and elevated; base recedes and elevated advances, and drop shadows are less effective in Dark Mode, so the system conveys elevation with lighter background values instead. Prefer the system background colors. → Directly produces the elevated-dark decision in 0.5.3, the three-tier model in 0.5.6 row 1, and anti-pattern AP-02. | 2026-08-05 (via search result summary of the HIG Dark Mode page; page body not fetched directly) |
| HIG-03 — developer.apple.com/design/human-interface-guidelines/live-activities (interaction guidance, corroborated by developer.apple.com/news/?id=qpqf1gru) | Lock Screen and Dynamic Island presentations do not support interactive controls; avoid displaying anything that resembles a button, and tapping the Live Activity must open the app directly at the relevant content rather than requiring navigation. → Directly produces AC E03-F01-AC11 (DEEP_LINK) and the Section 17.3 deep-link contract `tidewindow://window/{id}`. | 2026-08-05 (via search result summaries; page bodies not fetched directly) |

> Verification honesty: the three rules above were read from search-result extracts of the named Apple pages during PRD generation on 2026-08-05, not from a full fetch of each page body. They must be re-verified against the live HIG pages at Phase 1 exit before G-14 is signed off. No rule above is paraphrased from memory alone.

#### 0.5.9 Handoff to the build framework

> The iOS Claude Code Framework (v25.2+) reads this section at `/init-prd`, slices it to `.claude/context/design-direction-prd.md`, and `/design-direction` then **ratifies** it — re-verifying the HIG anchors (0.5.8 explicitly flags what still needs a full-page re-fetch) and the benchmark claims, adding the framework-specific pieces (the GATE 8 single-use-component exception list, the AppFonts/AppTheme consequence block) and logging any disagreement — instead of authoring a second, independent thesis. Framework FW-GATE-18 (Aesthetic Verdict) then scores every rendered screen against it.
>
> The two rows the framework should lean on hardest: **0.5.7 AP-01 through AP-07** (a screen can be failed against any of them mechanically) and **0.5.1 The Window Band** (if a rendered screen does not make the band the brightest element present, the screen is wrong).

## ⛩ QUALITY GATES OVERVIEW

> 14 Quality Gates MUST PASS before moving to the next Phase. Gate failure = stop & fix, do NOT skip. This is a contract between PO, Design, Dev, and QA.

| Gate | Name | Pass Condition | Phase |
|---|---|---|---|
| G-01 | Zero Ambiguity | Every NFR has a number + specific device model + measurement tool. Forbidden: "fast", "smooth", "logical", "good" | Phase 0→1 |
| G-02 | Domain Rules Complete | Every Domain Rule has all 6 components: Trigger / Pre-cond / Behavior / Post-cond / Exception / Test ID | Phase 1→2 |
| G-03 | Motion Tokens Defined + derived | Every AppMotion token referenced in Features has a definition in Section 14 first; 14.1 values filled and derived; 14.5/14.6/14.7 contain zero placeholders | Phase 1→2 |
| G-04 | Cross-Validation 100% | Every Domain Rule has ≥1 Data Model field + ≥1 Feature AC + ≥1 AppError case. Empty cell = fail | Phase 2→3 |
| G-05 | Risk Mitigations Concrete | Every risk has a concrete mitigation with owner and date | Phase 2→3 |
| G-06 | Security Contract Complete | Every PII field and network call has an entry in Section 20.2 and 20.3 | Phase 3→4 |
| G-07 | P0 Features — All 12 Edges | Every P0 feature has ACs for all 12 edge cases: EMPTY_STATE through RTL_LAYOUT | Phase 3→4 |
| G-08 | Component Catalog Stable | Every UI pattern used ≥2 times is in Section 13. New tokens NOT added mid-sprint | Phase 3→4 |
| G-09 | AppRoute Complete | Every screen has an AppRoute enum case. NO string-based NavigationLink | Phase 4→5 |
| G-10 | Interaction Spec Complete | Every list, form, sheet has a spec in Section 16 | Phase 4→5 |
| G-11 | Native Integration Verified | Deep links, push notifications, Live Activity tested on a physical device | Phase 5→6 |
| G-12 | Accessibility Audit Pass | VoiceOver order table correct per screen, 0 traps, "Disabled" is NOT a reduced motion fallback | Phase 6→7 |
| G-13 | Analytics Live | Every P0 event fires in the dashboard. Funnel visible. A/B hooks connected to FeatureFlags.swift | Phase 7→8 |
| G-14 | Premium Aesthetic Direction Locked | Section 0.5 written and complete: 1 direction + 1 signature moment; 4 benchmark rows incl. explicit do-not-copy and rejected approach; 7 anti-patterns; 3 cited HIG anchors; all 5 premium signals specced; Section 0.3 hexes trace to 0.5.3; Section 14.1 values derive from 0.5.5 | Phase 2.5→3 |

## Section 1 — EXECUTIVE SUMMARY

> Purpose: A <5-minute overview for C-level & stakeholders. Written after all other sections were complete.

| Field | Content |
|---|---|
| 1.1 Product Vision | For the shore fisher, clammer, surfer or coastal field worker — who currently cross-reads a tide table, a wind forecast and a personal notes file three to five times a week, in the dark, to decide whether tonight is worth a 40-minute drive — TideWindow is the marine planning instrument that scores every upcoming tide window at their own saved spots against their own rules and returns a ranked go / don't-go list. Unlike Tides Near Me, Fishbrain and Windy, we let the user encode their hard-won local knowledge as machine-checkable rules and put the resulting verdict on the Lock Screen. |
| 1.2 Core Problem | The decision requires three incompatible sources. NOAA CO-OPS gives tide extremes per station but has no concept of wind, and no concept of "my spot" — only stations. MET Norway gives wind and gust at a coordinate but no water level. OpenStreetMap knows where the boat ramp and the parking are; neither of the other two does. The user performs the join manually, and the join is the entire task. Measured cost: 6–10 minutes per check (assumed: derived from the three-source workflow described in the brief; to be validated in Phase 0 user interviews, Q-001), 3–5 times weekly, at a time of day when a phone is the only available device. |
| 1.3 Business Opportunity | US recreational saltwater fishing participation is on the order of 12–13 million anglers annually (assumed: NOAA Fisheries Recreational Fisheries Statistics order-of-magnitude; exact figure to be sourced before the Section 6 TAM row is signed off, Q-002). Existing paid marine apps in this category sustain $4.99–$9.99/month tiers, which establishes willingness to pay for windows a user trusts. Urgency: ActivityKit and WidgetKit are now mature enough (iOS 17+) that the Lock Screen presentation — the actual differentiator — is buildable by a solo developer in a 5–6 week window, and that advantage compresses as incumbents ship Live Activities. |
| 1.4 Proposed Solution | The user saves spots. Each spot binds to the nearest CO-OPS prediction station and carries a rule set (tide stage, height band, wind speed and direction, cloud, light). TideWindow derives every candidate window from the station's high/low predictions, enriches it with the MET Norway forecast at the spot's coordinate, scores it against the rules, and presents one ranked list. The user arms one window; a Live Activity runs it on the Lock Screen. |
| 1.5 North Star Metric | **Armed windows acted on per active user per week** — a window the user armed AND confirmed attendance for via the post-window one-tap prompt. |
| 1.6 Key Success Metrics | NSM ≥ 1.5 acted-on windows / active user / week by end of Q2 post-launch │ D7 retention > 35% │ D30 retention > 20% │ Trial-to-paid conversion > 8% │ Crash rate < 0.1% of sessions (7-day rolling) │ Verdict data freshness: > 95% of displayed verdicts backed by a forecast fetched < 3h prior |
| 1.7 MVP Scope | Four P0 features, all tied to Section 23 Phase 4: E01-F01 Spot Capture & Station Binding · E02-F01 Tide Window Derivation · E02-F02 Rule-Based Scoring & Ranked Verdict · E03-F01 Live Activity for the Armed Window. |
| 1.8 Timeline Overview | Discovery 2026-08-10 → Requirements Lock 2026-08-17 → Architecture 2026-08-24 → Core Infra 2026-08-31 → P0 Features 2026-09-14 → P1 2026-09-21 → Native Integration 2026-09-25 → Accessibility & Polish 2026-09-29 → Analytics & Beta 2026-10-05 → Submission 2026-10-09 → Launch 2026-10-15. Solo developer, 5–6 weeks of build inside a ~9-week calendar. |

## Section 2 — DOCUMENT INFORMATION

### 2.1 Change Log

| Version | Date | Author | Description of Changes |
|---|---|---|---|
| v0.1 | 05/08/2026 | Senior PO | Document initialized from template v6.3. Phase 0–2.5 complete; Section 0.5 Premium Aesthetic Direction written. |
| v0.2 | 2026-08-17 | Senior PO | Post-review at Requirements Lock: resolve Q-001 through Q-008, re-verify the three HIG anchors in 0.5.8 against live pages, re-check competitor listings. |
| v1.0 | 2026-08-24 | Senior PO | Official approval at Architecture Design exit — all 14 Gates green |

### 2.2 Approval Matrix

| Role | Name | Dept | Date | Signature |
|---|---|---|---|---|
| Product Owner | | Product | | |
| Tech Lead / Architect | | Engineering | | |
| UX Lead / Designer | | Design | | |
| QA Lead | | Quality | | |
| Business Stakeholder | | Business | | |
| Security / Privacy Lead | | Security | | |

> Solo-developer project: the same individual may hold multiple roles, but each row must be signed separately so that the Gate review for that discipline is explicitly performed rather than implied.

## Section 3 — STAKEHOLDERS & TEAM

> R=Responsible A=Accountable C=Consulted I=Informed

### 3.1 RACI Matrix

| Activity | PO | Dev | Design | QA | Lead |
|---|---|---|---|---|---|
| Defining Requirements | A/R | C | C | I | I |
| JTBD & UX Research | C | I | A/R | I | I |
| Domain Model & Business Rules | C | A/R | I | C | C |
| Scoring formula validation vs field outcomes | A/R | C | I | R | C |
| UI/UX Design & Prototyping | A | C | R | I | I |
| Technical Architecture | I | A/R | I | C | A/R |
| Motion & Emotion Design | C | C | A/R | I | I |
| AppMotion.swift codegen | I | A/R | C | I | I |
| Feature Implementation | I | A/R | C | C | I |
| Third-party API TOS compliance (User-Agent, caching, attribution) | A | R | I | C | A/R |
| Security Review | I | A/R | I | I | A/R |
| Accessibility Audit | C | C | C | A/R | I |
| Quality Gates Review | A/R | C | C | C | C |
| App Store Submission | A/R | C | I | C | I |
| Go-to-Market | A/R | I | C | I | I |

### 3.2 Stakeholder Map

| Name / Organization | Role | Influence | Expectations & Concerns |
|---|---|---|---|
| Solo developer / founder | PO + Dev + Design | 🔴 High | Ship a portfolio-grade ActivityKit + Swift Concurrency showcase inside 6 weeks without cutting the accessibility or security contract |
| NOAA CO-OPS (User Services) | Data provider | 🔴 High | Expects the `application=` identifier on every request and expects clients to space out calls; can throttle a heavy client with no prior notice |
| MET Norway (api.met.no) | Data provider | 🔴 High | Expects a unique identifying User-Agent with contact info, coordinates truncated to 4 decimals, and honoured `Expires` / `If-Modified-Since`. Non-compliance returns 403 and can escalate to a permanent block |
| OpenStreetMap / Overpass public instances | Data provider | 🟡 Medium | Per-IP slot-based load shedding; expects heavy users to self-host. ODbL attribution required |
| Apple App Review | Gatekeeper | 🔴 High | Privacy Manifest complete; Live Activity used for a genuinely bounded live event, not persistent branding; subscription disclosure per 3.1.2 |
| Beta cohort (TestFlight, target 25 users) | End users | 🟡 Medium | Wants verdicts that match what they find when they arrive; will judge the product on false-GO rate, not on UI |

## Section 4 — APP OVERVIEW

> Single source of truth for app identity. Every team member MUST read this section before starting any task.

| Field | Value |
|---|---|
| App Name | TideWindow — 10 characters |
| Bundle ID | com.tidewindow.ios |
| Platform | iOS 17+ (primary) │ iOS 18+ (preferred) |
| Min iOS Target | iOS 17.0 — Reason: ActivityKit Lock Screen presentation, SwiftData `@Model`, and the Observation framework are all iOS 17 APIs and all three are load-bearing. iOS 17+ coverage to be confirmed against App Store Connect Analytics before Requirements Lock (Q-003) |
| Target Users (Behavior Archetype) | **The Window Chaser** (primary) │ The Weekend Provisioner │ The Coastal Surveyor |
| Core Value Proposition | Scores every upcoming tide window at the user's own saved spots against the user's own rules, so the decision to drive out takes ten seconds instead of ten minutes of cross-reading three sources. |
| North Star Metric | Armed windows acted on per active user per week (armed + attendance confirmed) — NOT DAU/MAU, NOT sessions |
| D1/D7/D30 Retention Targets | D1 > 55% │ D7 > 35% │ D30 > 20% |
| Crash Rate Ceiling | < 0.1% of sessions (Apple Organizer 7-day rolling) |
| App Store Category (Primary) | Weather │ Secondary: Navigation |
| **Visual Identity Direction** (Phase 2M) | **Clinical-precision** — instrument-panel layout, elevated-dark surface tiers, monospaced numerics, one accent hue, zero decorative imagery. Full spec: Section 0.5.1 |
| **Emotional Register** (Phase 2M) | **clinical-precise** — confidence through visible provenance (station ID, datum, timestamp), not through reassurance |
| **The ONE Signature Moment** (Phase 2M) | **The Window Band** — the accent band under the tide curve that fills left-to-right in real time as the window runs, geometrically identical on the Spot Detail screen and in the Lock Screen Live Activity |
| Monetization Model | Freemium → Subscription: TideWindow Pro $4.99/month or $39.99/year, 7-day free trial. Free tier: 3 saved spots, preset rules, 7-day horizon, no Live Activity |
| Out of Scope (V1) | Currents predictions (CO-OPS `currents_predictions`) — Phase 2 │ Swell/wave height (requires a fourth source) — Phase 2 │ Non-US coastal coverage — blocked on a non-CO-OPS tide source, Phase 4 │ Catch logging, social feed, photo sharing — **not planned, ever** (see anti-pattern AP-04 rationale and Section 0.5.2 do-not-copy) │ Apple Watch app — Phase 3 │ Sharing a spot with another user — Phase 2 |

## Section 5 — USER RESEARCH & UX PSYCHOLOGY

> Phase 0 outputs — complete BEFORE any UI design decision. Every feature traces back here.

### 5.1 User Personas

> ⚠️ Persona = BEHAVIOR ARCHETYPE, NOT a demographic. Demographics placed LAST to avoid anchoring bias.

| PERSONA 1 | The Window Chaser |
|---|---|
| 🎯 Goals (Functional) | Pick the single best window in the next 72 hours across 4–9 known spots │ Avoid driving out on a window that turns out to be unfishable │ Stop re-deriving the same rule from memory every time |
| 😣 Pain Points | Cross-reading three sources takes 6–10 minutes and is done 3–5× weekly, usually after dark │ Personal spot rules live in a Notes file that is never actually cross-referenced, so a good window at a less-used spot gets skipped │ Tide tables give extremes only, so "the last two hours of the ebb" has to be interpolated in their head |
| 💡 Motivations & Emotions | Wants to feel: **confident**, **in-control**, **not second-guessing**. Explicitly does NOT want to feel entertained or rewarded |
| 📱 Tech Behavior | iPhone, one-handed, screen dimmed, often in a vehicle or on a dark shore. Already pays for at least one weather or marine app. Comfortable with numbers, hostile to fluff |
| 💬 Representative Quote | "I don't need it to tell me the tide. I need it to tell me whether tonight is the night, before I put the rods in the truck." |
| 📊 Demographics (supplementary) | Age: 25–60 │ Gender: skews male │ Occupation: mixed, often shift work │ Income: mid │ Location: US coastal and Great Lakes ← placed last, not used as anchor |

| PERSONA 2 | The Weekend Provisioner |
|---|---|
| 🎯 Goals (Functional) | Find the deepest minus tide in the next two weeks │ Confirm there is legal parking and a walkable access path near the flat │ Commit to a plan days ahead with other people depending on it |
| 😣 Pain Points | Annual tide booklet gives numbers but no wind and no access │ Arrives to find no parking, or the flat already covering │ Cannot plan more than a few days out without opening a desktop browser |
| 💡 Motivations & Emotions | Wants to feel: **prepared**, **capable**, **not scrambling** |
| 📱 Tech Behavior | iPhone, plans on the couch on a Wednesday evening. Screenshots things to share in a group chat |
| 💬 Representative Quote | "Tell me which Saturday, and tell me where I'm parking." |
| 📊 Demographics (supplementary) | Age: 30–65 │ Occupation: mixed │ Location: US Pacific Northwest, New England, Gulf ← placed last |

| PERSONA 3 | The Coastal Surveyor |
|---|---|
| 🎯 Goals (Functional) | Find when observed or predicted water level crosses a specific threshold at a specific station │ Schedule a crew against that crossing │ Cite the station and datum in a field record |
| 😣 Pain Points | Manual CO-OPS queries per station │ Interpolating between published extremes introduces error they cannot document │ No mobile tool exposes the datum alongside the number |
| 💡 Motivations & Emotions | Wants to feel: **trusted**, **in-control**, professionally defensible |
| 📱 Tech Behavior | iPhone in the field, iPad or desktop in the office. Will check the app against the official NOAA page at least once and abandon it if they disagree |
| 💬 Representative Quote | "If it can't tell me which datum it's using, I can't put it in a report." |
| 📊 Demographics (supplementary) | Age: 28–55 │ Occupation: survey, marine construction, shellfish management, academic field work ← placed last |

### 5.2 Jobs-to-be-Done Canvas

| Persona (Archetype) | Functional Job "When… I want… so I can…" | Emotional Job "so I feel…" + Design Implication |
|---|---|---|
| The Window Chaser | When I finish work and I'm weighing whether to drive out tonight, I want to see which of my spots is worth it and at exactly what time, so I can commit to one window instead of cross-reading three sources in the dark. | Emotion: **confident, not second-guessing** / Design: the home screen is a ranked verdict list, not a tide chart. The chart is the proof, one tap down. If the first paint requires the user to interpret anything, the design has failed. |
| The Weekend Provisioner | When a big minus tide is coming this weekend, I want to know which flat is exposed longest and where I can legally park, so I can plan a trip other people are relying on. | Emotion: **prepared, not scrambling** / Design: the horizon must extend past the forecast horizon with tide-only windows explicitly flagged, and access points (parking, ramps, paths) are first-class objects on the spot, not a map afterthought. |
| The Coastal Surveyor | When I need a specific water level at a specific station, I want to see the crossing time with the datum and the source stated, so I can put it in a field record. | Emotion: **trusted, professionally defensible** / Design: every numeral carries unit + datum + timestamp in the same accessibility element (AP-05). The station ID is visible, tappable, and links out to the NOAA station page. |

> **JTBD CONFLICT [JC-001]:** Persona 3's job requires exposing raw water-level series and datum machinery on the main surface; Persona 1's job requires the main surface to carry a verdict and nothing else. Resolution: the verdict list is the default surface for all personas, and the provenance layer (station, datum, model run, observed vs predicted) lives one tap down on Spot Detail, always present, never on the ranked list. Logged as RK-09 (Business) in Section 24.1 and as A/B hook `FeatureFlags.provenanceOnRow` in Section 21.3.

### 5.3 Emotional Journey Map

| Journey Phase | Target Emotion (specific) | UX Mechanism | Validation Signal |
|---|---|---|---|
| Discovery | skeptical → intrigued | App Store screenshot SS-01 shows a ranked verdict list with real station names, not a tide curve. The first three lines of the description name the three-source problem explicitly | App Store product page conversion rate > 4% |
| Onboarding Step 1 | curious, no pressure | Location permission is NOT requested. Step 1 asks only "where do you fish?" with a map search field; "Use my location" is an optional secondary button | Step 1 completion > 90% |
| Onboarding Step 2 | in-control | The nearest CO-OPS station is proposed with its distance and name; the user can accept or pick another from a list of the 5 nearest | Step 2 completion > 85% |
| Onboarding Step 3 | recognised | Three rule presets shown ("Last of the ebb", "Deep minus tide", "Dawn glass-off"), each stated in plain language with the exact thresholds visible. No account, no sign-in | Step 3 completion > 80% |
| First Value Moment (FVM) | accomplished, confident | The ranked list renders with a real scored window for the spot just created. Target: **< 90 seconds and ≤ 4 steps from first launch** | FVM completion > 70% within the first session |
| Regular Use (Habit Loop) | effortless, in-flow | Open → ranked list is already correct → decide. Target: **decision in < 10 seconds from cold launch**. Habit trigger is the user's own schedule, reinforced only by the Live Activity of a window they armed | D7 retention > 35%; median time-to-decision < 10s (measured app_opened → window_armed or app backgrounded) |
| Error Moment | helped, not blamed | Forecast unavailable never blanks the screen: the tide-only verdict is shown, capped at MARGINAL, with a `colorWarning` "Wind data unavailable — tide only" banner and a Retry. Copy never implies user error | Error recovery rate > 70% (retry tapped or session continues) |
| Churn Risk | re-invited, not guilted | The single churn trigger is a false GO — the user drove out and it was bad. Intervention: the post-window one-tap "How was it?" prompt fires in-app (never as a push) and a "worse than scored" answer opens the rule with the specific factor that scored highest highlighted, so the miss becomes a rule refinement instead of a broken promise. **No re-engagement push exists (AP-06)** | Rule-edit rate after a "worse than scored" response > 40% |

### 5.4 Cognitive Load Budget

| Screen | Decisions (N) | Primary Action (dominant) | Progressive Disclosure | Complexity |
|---|---|---|---|---|
| Windows (ranked list) | 1 | Tap the top window row — dominant because it is the only row whose score bar is filled in `colorAccent` at `.headline` Semibold, at the top of the list, with everything below it in `colorTextSecondary` at lighter weight | Rationale strings are one line truncated; full factor breakdown revealed on tap. Days beyond today revealed on scroll | SIMPLE |
| Spot Detail | 2 (arm this window / scrub to another) | "Arm Window" — full-width, `colorAccent` fill, pinned below the curve | Tier 1: curve + band + verdict + arm button. Tier 2 (on scroll): factor breakdown, access points. Tier 3 (on tap): station provenance sheet, raw prediction table | MODERATE |
| Add Spot | 3 (place pin / confirm station / choose preset) | "Next" — one decision per step, three steps, never all on one screen | Enforced by step separation: the station list and the preset list are separate steps, never co-visible | MODERATE (by construction) |
| Rule Editor | 5+ (stage, height band, gust ceiling, wind arc, cloud/light) | "Save" — but the live score-bar preview at the top is what the eye lands on | **Mandatory progressive disclosure plan:** the editor opens with Stage + Gust only (the two factors carrying 80% of score weight). "More conditions" reveals height band; a second tap reveals wind direction arc; a third reveals cloud and light. Order is fixed and matches the scoring weight order so the user tunes the highest-impact factor first | COMPLEX |
| Spots (map + list) | 2 (select spot / add) | "+" in the nav bar | Spot rows show name + station only; rules and access points on tap | SIMPLE |
| Settings | 3 (units, subscription, data sources) | None dominant — this is a settings screen and dominance would be wrong | Data source attribution and cache controls in a footer section | SIMPLE |
| Paywall | 1 (start trial) | "Start 7-day free trial" — `colorAccent` fill, the only accent element on screen | Feature comparison table is scroll-revealed below the fold; annual/monthly toggle above the CTA | SIMPLE |

### 5.5 Behavioral Design Patterns

> ⚠️ Only applied where genuinely serving user goals. Manipulative patterns = ABSOLUTELY FORBIDDEN. Three of the five standard patterns are deliberately NOT used here; the reason is stated rather than the row omitted.

| Pattern | Feature Applied | Implementation Mechanism + Concrete Example | Success Metric |
|---|---|---|---|
| Variable Reward | **NOT USED** | Deliberately excluded. A variable reward on a forecast tool trains the user to open the app for the feeling of checking rather than to make a decision, which directly opposes the North Star (windows acted on, not sessions). Any implementation would also require celebratory motion, forbidden by AP-04. | — |
| Progress Visibility | E01-F01 Add Spot | Three-step onboarding shows a 3-dot progress indicator at `.footnote`, no animation on advance beyond `AppMotion.screenEnter`. Progress is shown because the user needs to know the setup is short, not to create momentum. | Onboarding completion > 80% |
| Loss Aversion | **NOT USED** | Deliberately excluded. The obvious implementation ("this window closes in 2h!") manufactures urgency from a natural process and would degrade exactly the trust the product sells. The Live Activity countdown is factual, not framed as loss, and it only exists for a window the user explicitly armed. | — |
| Social Proof | **NOT USED** | Deliberately excluded. There is no social layer (Section 0.5.2 do-not-copy). A "12,000 anglers use TideWindow" line on the paywall would be the only instance and is not worth introducing a claim we would then need to keep true. | — |
| Commitment & Consistency | E04-F01 Rule Editor | The user writes their own rules in step 3 of onboarding (choosing a preset) and refines them after each window. Because the rules are the user's own encoded knowledge, the switching cost is knowledge they authored — not data we hold hostage. Rules are exportable as JSON from Settings, deliberately, so the commitment is voluntary. | Rule-edit rate within first 14 days > 45% |

### 5.6 Mental Model Alignment

| Interaction Pattern | User's Prior Mental Model | Our Implementation | Delta | Bridge Strategy |
|---|---|---|---|---|
| Reading a tide "time" | From tide tables: tides are four discrete events per day (two highs, two lows) | We present continuous *windows* (spans), derived by interpolating between extremes | **Significant** | Familiar metaphor + teaching moment: the Spot Detail curve always shows the two bracketing extremes labelled with their published times and heights, and the window band is drawn *between* them, so the user sees the derivation. Onboarding step 3 preset names use the user's own vocabulary ("Last of the ebb"), not ours ("stage fraction 0.6–1.0") |
| "Score" on a 0–100 scale | From other apps: a score is a rating of quality, often opaque | Our score is a weighted sum of four factors the user configured, fully decomposable | **Minor** | Tapping any score opens the factor breakdown showing each factor's contribution in points. No score is ever shown without that breakdown one tap away |
| Picking a spot on a map | From Maps: a pin is a place with an address | Our spot is a coordinate that is also *bound to a station* up to 40 km away | **Breaking** | Onboarding step 2 is dedicated entirely to this bridge: it shows the proposed station name, its distance, and one line of copy stating that tide predictions come from that station, not from the pin. The station chip remains visible on every screen showing that spot's numbers |
| Wind direction | From weather apps: an arrow, or "NW" | Rules use a *preferred bearing arc* (a direction plus a tolerance) | **Significant** | Gestural affordance: the rule editor's direction control is a compass dial the user drags to set both centre and arc width, with a live count of how many of the next 20 windows would pass. Never a numeric bearing text field |
| Arming a window | No prior model — closest is setting an alarm | Arming starts a Live Activity and optionally a notification | **Significant** | Onboarding does not teach this. The first time a GO verdict appears, the "Arm Window" button carries a one-time `.footnote` caption: "Puts a countdown on your Lock Screen." Dismissed permanently after the first arm |

## Section 6 — MARKET & COMPETITIVE ANALYSIS

### 6.1 Market Context

| Category | Content |
|---|---|
| TAM (Total Addressable Market) | US recreational saltwater anglers ~12–13M annually, plus recreational shellfish harvesters and US surf participation ~3.5–4M (assumed: order-of-magnitude from NOAA Fisheries Recreational Fisheries Statistics and Outdoor Industry Association participation reports; exact figures and years must be sourced before this row is signed off — Q-002). Addressable subset is the iPhone-owning, condition-planning portion of that population |
| SAM (Serviceable Addressable Market) | US + Great Lakes coastal users only, because CO-OPS coverage is US and Great Lakes only. Excludes all non-US coastline in V1 |
| SOM (Serviceable Obtainable Market) | 3,000–6,000 paying subscribers in the first 18 months (assumed: solo-developer organic and category-search acquisition with no paid marketing budget; the range is a planning assumption, not a forecast — Q-004) |
| Market Trends (3–5) | (1) Live Activities are now an expected surface for time-bounded events, and no incumbent in this category ships one — a closing window. (2) Free, key-free public science APIs (CO-OPS, MET Norway) have removed the backend cost floor for this category, so the moat is the rule engine, not the data. (3) Category incumbents are drifting toward social/engagement models, leaving the pure-instrument position open. (4) iOS 17+ adoption is high enough that ActivityKit + SwiftData can be assumed rather than gated (pending Q-003) |
| Regulatory / Legal | No GDPR data-subject obligations if no account and no server (V1 stores everything on-device + private CloudKit). MET Norway data is CC BY 4.0 — **attribution is mandatory and must be visible in-app**. OpenStreetMap/Overpass data is ODbL — **attribution mandatory**. NOAA data is US Government work, public domain, but the `application=` identifier is expected on every request. App Store Guideline 3.1.2 (auto-renewable subscriptions) applies to the Pro tier |

### 6.2 Competitive Landscape

| Competitor | Strengths | Weaknesses | Differentiator | Rating | Price / Model |
|---|---|---|---|---|---|
| Tides Near Me | Instant, zero-friction tide answer; excellent cold-launch discipline | Tide only — no wind, no rules, no verdict, no per-spot concept; the user still does the join | We do the join | ⭐ 4.5/5 (assumed: App Store rating not re-fetched in this pass — Q-005) | Free / small paid tier |
| Fishbrain | Large community, catch data, species intelligence | Social-first: the feed competes with the decision; conditions are one tab among many; subscription is expensive relative to the planning use case | We are a decision instrument with no feed, at a lower price | ⭐ 4.5/5 (assumed — Q-005) | Freemium, ~$99/yr Pro |
| Windy / Windy.app | Best-in-class wind and model visualisation; excellent linked scrubbing | Weather-first: tide is secondary or absent; no per-spot rule encoding; no go/no-go verdict; overwhelming for a 10-second decision | Verdict over visualisation; our scrubber borrows their linked-layer idea and drops the model-picker complexity | ⭐ 4.6/5 (assumed — Q-005) | Freemium, subscription |
| NOAA Tides & Currents (web) | Authoritative source; free; full station metadata | Not an app; no wind; no personalisation; unusable one-handed in the dark | We cite it, link to it, and never contradict it | — | Free |
| 🏆 **TideWindow** | Per-spot user-authored rules; single ranked verdict; Live Activity on the Lock Screen; full provenance on every numeral | US + Great Lakes only in V1; no swell; no currents; depends on three third-party services with no SLA | The only app where the user's own local knowledge is the scoring function | — | Freemium, $4.99/mo or $39.99/yr |

### 6.3 Product Positioning

| Field | Content |
|---|---|
| Unique Value Proposition | The rule set is the product. Competitors show the user data and let them judge; TideWindow lets the user encode the judgement once and then applies it to every window at every spot, forever. |
| Positioning Statement | "For the shore fisher, clammer or coastal field worker who is tired of cross-reading a tide table, a wind forecast and a personal notes file in the dark, TideWindow is the only marine planning instrument that scores your spots by your rules and puts the next window on your Lock Screen, unlike Tides Near Me which shows only tides, Windy which shows only weather, and Fishbrain which shows you other people." |

## Section 7 — PRODUCT GOALS & OKRs

### 7.1 North Star Metric

| ⭐ North Star Metric | **Armed windows acted on per active user per week** |
|---|---|
| 🎯 Target (6 months) | ≥ 1.5 acted-on windows per active user per week, for ≥ 50% of weekly active users |
| 📏 Measurement | Numerator = count of `window_attendance_confirmed` events with `attended=true`. Denominator = weekly active users (≥1 `app_opened` in the ISO week). A window counts only if it was armed (`window_armed`) and the post-window prompt was answered. Reported weekly, Monday 00:00 UTC, from the analytics dashboard |
| 🔗 Tied to OKR | Drives O1 (the product actually changes what the user does) and is the guardrail on O3 (revenue must follow use, not the reverse) |

### 7.2 OKRs

| # | Objective / Key Result | Target | Deadline |
|---|---|---|---|
| O1 | The user trusts a TideWindow verdict enough to act on it without checking another source | | Q4 2026 |
| KR1.1 | Share of armed windows where the post-window response is "as scored" or "better than scored" | 0% → 70% | 2026-12-31 |
| KR1.2 | Median time from `app_opened` to `window_armed` or backgrounding | baseline → < 10s | 2026-11-30 |
| KR1.3 | Share of displayed verdicts backed by a forecast fetched < 3h prior | 0% → 95% | 2026-11-15 |
| O2 | Setup is short enough that a first-time user reaches a real scored window in one sitting | | Q4 2026 |
| KR2.1 | FVM completion within the first session | 0% → 70% | 2026-11-15 |
| KR2.2 | Median install → first scored window | baseline → < 90s | 2026-11-15 |
| KR2.3 | D7 retention | 0% → 35% | 2026-12-31 |
| O3 | The Pro tier is bought for the rule engine, not for a lifted cap | | Q1 2027 |
| KR3.1 | Trial start → paid conversion | 0% → 8% | 2027-01-31 |
| KR3.2 | Share of paying users who have edited at least one custom rule | 0% → 75% | 2027-01-31 |
| KR3.3 | Involuntary + voluntary monthly churn | — → < 6% | 2027-03-31 |

> **Leading indicators:** (1) rule-edit rate in the first 14 days, (2) number of saved spots per user at day 7, (3) share of sessions that end in an arm rather than a scroll.
>
> **Guardrail metrics — must NOT degrade while optimising the North Star:** crash rate < 0.1% of sessions │ cold launch < 400ms on iPhone 12 │ zero unrequested notifications (AP-06 — any occurrence is a P0 defect, not a metric regression) │ onboarding completion > 80% │ MET Norway request volume per user per day < 30 (TOS compliance) │ false-GO rate (post-window "worse than scored" on a GO verdict) < 15%.

### 7.3 In Scope vs Out of Scope

| ✅ IN SCOPE — WILL DO (V1) | ❌ OUT OF SCOPE — NOT DOING (this round) |
|---|---|
| • Spot capture with CO-OPS station binding • Window derivation from high/low predictions • Rule-based scoring with three presets • Ranked verdict list across all spots • Live Activity for one armed window • Access points via Overpass • Home/Lock Screen widget • Custom rule editor (Pro) • Subscription via StoreKit 2 • Private CloudKit sync of spots and rules | • Tidal currents predictions → Phase 2, needs a second station type and a different interpolation model • Swell/wave height → Phase 2, requires a fourth data source with its own TOS • Non-US coverage → Phase 4, blocked on a non-CO-OPS tide source • Catch log / social feed / photos → **not planned**, contradicts Section 0.5.2 and AP-04 • Apple Watch → Phase 3, Live Activity on watchOS deferred until the iPhone contract is proven • Multi-user spot sharing → Phase 2, would introduce a server and GDPR obligations V1 deliberately avoids • Android → not planned |

## Section 8 — TECH STACK

| Layer | Technology | Version / Details | Reason |
|---|---|---|---|
| Language | Swift 6 (strict concurrency) | Swift 6.2 — complete concurrency checking on, no new Obj-C | Scoring fans out N parallel network calls per refresh; compile-time data-race detection is the difference between a correct and a plausible TaskGroup |
| UI Framework | SwiftUI (iOS 17+) | `@Observable`, `NavigationStack`, `Canvas`, `TimelineView` | The tide curve and the window band are `Canvas` + `TimelineView`; no UIKit fallback needed |
| Architecture | MVVM + Clean Architecture | Protocol-first; Domain / Data / Feature / UI layers. Domain imports no SwiftUI and no SwiftData | The scoring engine (R-2.2.1) must be a pure function testable without a container or a network |
| Persistence | SwiftData | `@Model`, `#Predicate`, private CloudKit sync (`.automatic`) | Native iOS 17+, and private CloudKit means spots and rules survive device loss with no server and no GDPR controller obligations |
| Navigation | AppRoute enum | All destinations type-safe — Section 12.1 | Deep links from Live Activity and widget must resolve to a route on cold launch; string routes cannot be exhaustively tested |
| State Management | `ViewState<T: Equatable>` | idle / loading / loaded / empty / error | Partial-data states (tide-only, stale) are first-class in this app; an implicit nil would surface as a blank verdict |
| Error Handling | `AppError` enum | `LocalizedError`, `isRetryable` — Section 9.4 | Three third-party services with three distinct failure modes; each needs typed recovery |
| Dependency Injection | `@Environment(AppDependencies.self)` | Not a singleton — Section 13.2 | The scoring tests inject a fixed clock and canned station/forecast responses; a singleton would make deterministic tests impossible |
| Concurrency | Swift Concurrency | `async`/`await`, `actor`, `TaskGroup` with deadline | Scoring N spots = N station fetches + N forecast fetches merged under a 6s deadline (R-2.4.1); this is the portfolio showcase |
| Networking | `URLSession` (native) | Custom `URLSessionConfiguration` with a compliant `User-Agent`; `URLCache` honouring `Expires`/`If-Modified-Since` | MET Norway TOS requires exactly this caching behaviour and a compliant identifying User-Agent; a third-party wrapper would obscure the header contract that keeps us un-blocked |
| Tide data | NOAA CO-OPS Data Retrieval API | `https://api.tidesandcurrents.noaa.gov/api/prod/datagetter` — no key, no registration. `product=predictions&interval=hilo` (10-year cap), `product=water_level` (6-min, 1-month cap), `product=water_temperature`. `datum=MLLW` mandatory. `application=TideWindow_iOS` on every request | Authoritative US tide source, key-free, and the only source with harmonic and subordinate station coverage for US + Great Lakes |
| Forecast data (first) | US National Weather Service | `https://api.weather.gov/points/{lat},{lon}` then `/gridpoints/{office}/{x},{y}`. Free for any use, no key. **Mandatory:** identifying `User-Agent`, max 4 decimals. Cached 1 h | The rules are gust limits, and this is the source with gusts for US coasts: 7 days, in steps of 1–12 h that each cover a whole interval |
| Forecast data (fallback) | MET Norway Locationforecast 2.0 | Used outside the US or when the National Weather Service fails. It has no gusts there, so its scores are `.estimated`. `https://api.met.no/weatherapi/locationforecast/2.0/complete`. Free incl. commercial use, CC BY 4.0. **Mandatory:** identifying `User-Agent` with contact info (403 without), coordinates truncated to **max 4 decimals** (403 with 5+), honour `Expires` and send `If-Modified-Since` | Free global wind and cloud with no key and no cost ceiling; the TOS obligations are cheap and fully enforceable in one `URLSession` configuration |
| Geo context | Overpass API (OpenStreetMap) | Public instance, Overpass QL, ODbL. Queries `amenity=parking`, `leisure=slipway`, `man_made=pier`, `highway=footway` within a 1.5 km radius of a spot | The only free source that knows where the user actually parks; CO-OPS has no concept of a place |
| Security | `KeychainManager` + `AppLogger` | OSLog `.private` for coordinates — Section 20.2 | No API keys exist in this app (all three services are key-free), so the Keychain protects the StoreKit entitlement cache and precise spot coordinates instead |
| Motion / Animation | `AppMotion.swift` (generated) | Spring + Duration tokens — Section 14, values derived from Section 0.5.5 | Single source of truth; Claude Code generates from Section 14 |
| Analytics | `AnalyticsService` protocol | `AnalyticsEvent` enum — Section 21 | Protocol-based; V1 ships a first-party on-device implementation plus an opt-in aggregate uploader, so no third-party SDK enters the Privacy Manifest |
| Crash Reporting | Xcode Organizer (MetricKit) only in V1 | No third-party crash SDK | Avoids a third-party data collector in `PrivacyInfo.xcprivacy` and a required-reason API declaration for a solo-developer V1 |
| IAP | StoreKit 2 | `Product.SubscriptionInfo`, `Transaction.currentEntitlements`, on-device verification | Native, async, no receipt server needed for a single non-consumable subscription group |
| Live Activity | ActivityKit + WidgetKit | `Activity<TideWindowAttributes>`, `.staleDate`, local updates from the app + `BGProcessingTask` refresh | The signature moment; local updates avoid needing an APNs push server in V1 |
| Widgets | WidgetKit | `TimelineProvider` populated from cached predictions, entries every 30 min out to 48h | Tide predictions are computed far ahead, so the timeline needs zero network at render time |
| Testing | Swift Testing (`@Test`, `#expect`) | ≥ 80% coverage on Domain + ViewModel; scoring engine at 100% branch | Every AC in Section 11 maps to a `@Test` function |
| Localization | String Catalog (`.xcstrings`) | `String(localized:)` everywhere; RTL tested with an Arabic locale | Units, datums and bearings all format differently per locale; type-safe strings are mandatory |
| CI/CD | Xcode Cloud | Build + test on PR; TestFlight on merge to `main` | Solo developer; zero-maintenance CI is worth more than configurability |
| Feature Flags | `FeatureFlags.swift` (enum) | Persisted in Keychain — Section 21.3 | A/B assignment must survive reinstall or the experiment is invalid |
| Accessibility | Full VoiceOver + Dynamic Type | reduceMotion respected — Section 19 | Apple HIG + WCAG AA + App Store 5.1.1; also the only way the numeric-heavy UI works at AX5 |

## Section 9 — DOMAIN MODEL

> Single source of truth for data structure, state transitions, business rules, and error handling. Gate G-02 + Gate G-04 check this section.

### 9.1 Entities

| Entity | Key Attributes (name: SwiftType, constraint, security) | Relationships |
|---|---|---|
| Spot | id: UUID (PK, unique — security: public) / name: String (required, 1–40 chars — security: public) / latitude: Double (−90…90, stored full precision — security: **PII-sensitive**, `.allowsCloudEncryption`) / longitude: Double (−180…180 — security: **PII-sensitive**, `.allowsCloudEncryption`) / forecastLatitude: Double (derived: latitude truncated to 4 dp — security: encrypted) / forecastLongitude: Double (derived: longitude truncated to 4 dp — security: encrypted) / status: SpotStatus (see 9.2 — security: public) / createdAt: Date (default `.now` — security: public) / updatedAt: Date (security: public) / sortIndex: Int (security: public) | → Station (many:1, nullify) / → WindowRule (1:1, cascade delete) / → AccessPoint (1:many, cascade delete) / → TideWindow (1:many, cascade delete) |
| Station | id: String (PK, CO-OPS 7-char station ID, unique — security: public) / name: String (from CO-OPS metadata — security: public) / latitude: Double (security: public) / longitude: Double (security: public) / stationType: StationType (.harmonic / .subordinate — security: public) / supportsContinuousPredictions: Bool (derived: `stationType == .harmonic` — security: public) / timeZoneIdentifier: String (security: public) / lastMetadataFetch: Date (security: public) | → Spot (1:many, nullify) / → TideExtreme (1:many, cascade delete) |
| TideExtreme | id: UUID (PK — security: public) / timestamp: Date (UTC, from `t` — security: public) / heightMeters: Double (canonical metres above datum — security: public) / kind: ExtremeKind (.high / .low — security: public) / datum: String (constant "MLLW" — security: public) / fetchedAt: Date (cache age — security: public) | → Station (many:1, cascade delete) |
| WindowRule | id: UUID (PK — security: public) / name: String (1–30 chars — security: public) / presetKey: String? (nil for custom — security: public) / stagePhase: StagePhase (.rising / .falling / .highSlack / .lowSlack — security: public) / stageFractionMin: Double (0.0–1.0 — security: public) / stageFractionMax: Double (0.0–1.0, > min — security: public) / heightMinMeters: Double? (nil = unconstrained — security: public) / heightMaxMeters: Double? (nil = unconstrained — security: public) / gustComfortKnots: Double (0–60 — security: public) / gustCutoffKnots: Double (> gustComfortKnots, ≤ 80 — security: public) / preferredBearingDegrees: Double? (0–359, nil = any — security: public) / bearingArcDegrees: Double (0–180, default 45 — security: public) / cloudMaxPercent: Double (0–100, default 100 — security: public) / lightPreference: LightPreference (.day / .night / .any / .dawn — security: public) / isCustom: Bool (security: public) | → Spot (1:1, cascade delete) |
| TideWindow | id: UUID (PK — security: public) / startAt: Date (UTC — security: public) / endAt: Date (UTC, > startAt — security: public) / midHeightMeters: Double (interpolated at window midpoint — security: public) / score: Int (0–100 — security: public) / verdict: Verdict (.go / .marginal / .skip — security: public) / confidence: WindowConfidence (.full / .tideOnly / .stale — security: public) / status: WindowStatus (see 9.2 — security: public) / tideFactor: Double (0.0–1.0 — security: public) / windFactor: Double (0.0–1.0 — security: public) / conditionFactor: Double (0.0–1.0 — security: public) / rationale: String (generated, ≤ 90 chars — security: public) / scoredAt: Date (security: public) | → Spot (many:1, cascade delete) / → ForecastSample (1:many, cascade delete) / → WindowOutcome (1:0..1, cascade delete) |
| ForecastSample | id: UUID (PK — security: public) / validAt: Date (UTC — security: public) / windSpeedMps: Double (security: public) / windGustMps: Double? (nullable — MET Norway omits gust at some steps — security: public) / windFromDegrees: Double (0–359 — security: public) / cloudAreaFractionPercent: Double (0–100 — security: public) / airTemperatureCelsius: Double? (security: public) / expiresAt: Date (from HTTP `Expires` — security: public) / fetchedAt: Date (security: public) | → TideWindow (many:1, cascade delete) |
| AccessPoint | id: String (PK, OSM element type + id, e.g. "node/1234567" — security: public) / kind: AccessKind (.parking / .slipway / .pier / .footpath — security: public) / name: String? (nullable — many OSM elements are unnamed — security: public) / latitude: Double (security: encrypted — co-located with a private spot) / longitude: Double (security: encrypted) / distanceMeters: Double (from spot — security: public) / attribution: String (constant "© OpenStreetMap contributors, ODbL" — security: public) / fetchedAt: Date (security: public) | → Spot (many:1, cascade delete) |
| WindowOutcome | id: UUID (PK — security: public) / respondedAt: Date (security: public) / attended: Bool (security: public) / assessment: Assessment? (.betterThanScored / .asScored / .worseThanScored — nil if not attended — security: public) / scoreAtArm: Int (immutable snapshot — security: public) | → TideWindow (1:1, cascade delete) |
| UserSettings | id: UUID (PK, single row — security: public) / unitSystem: UnitSystem (.metric / .imperial — security: public) / armLeadMinutes: Int (0–180, default 60 — security: public) / hasCompletedOnboarding: Bool (security: public) / analyticsOptIn: Bool (default false — security: public) / lastEntitlementCheck: Date (security: public) | — (no relationships) |

> **NEVER LOG combos:** `Spot.latitude` + `Spot.longitude` together in any form │ `Spot.name` + coordinates together │ `AccessPoint.latitude` + `AccessPoint.longitude` │ any full CO-OPS or MET Norway request URL containing a spot's coordinates (log the truncated forecast coordinate at `.private` only, never the full-precision pair).

### 9.2 State Machines

| Spot States | Specification |
|---|---|
| Valid States | `draft`, `unbound`, `active`, `archived` — exhaustive |
| Transitions | (draft) × [coordinateConfirmed] → unbound [guard: latitude and longitude valid] / (unbound) × [stationBound] → active [guard: station != nil AND distance ≤ 40 km, side effect: enqueue prediction fetch + Overpass access-point fetch] / (unbound) × [bindingFailed] → unbound [side effect: throw `AppError.noStationInRange(kilometers:)`, spot remains editable] / (active) × [stationUnbound] → unbound [side effect: purge that spot's TideWindow rows] / (active) × [archive] → archived [side effect: cancel any armed window for this spot] / (archived) × [restore] → active [guard: entitlement allows the resulting spot count, R-4.1.1] |
| Terminal States | None. `archived` is reversible by design — a user who downgrades must not lose spots, only access to them (R-4.1.3) |
| Invalid Transition | `throw AppError.validationFailed(field: "spot.status", reason: "Cannot transition from [X] to [Y]")` |

| TideWindow States | Specification |
|---|---|
| Valid States | `derived`, `scored`, `armed`, `running`, `completed`, `expired`, `voided` — exhaustive |
| Transitions | (derived) × [scoreComputed] → scored [guard: rule != nil, side effect: persist tideFactor/windFactor/conditionFactor + rationale] / (scored) × [arm] → armed [guard: entitlement `.pro` AND no other window in `armed` or `running` AND `endAt > .now`, side effect: schedule `Activity` start per R-3.1.1] / (armed) × [activityStarted] → running [side effect: Live Activity visible] / (armed) × [disarm] → scored [side effect: `Activity.end(dismissalPolicy: .immediate)`] / (running) × [windowEnded] → completed [side effect: `Activity.end` per R-3.1.2, present in-app outcome prompt] / (running) × [disarm] → scored [side effect: `Activity.end(.immediate)`] / (scored) × [endTimePassed] → expired [no side effect] / (scored) × [ruleEdited] → derived [side effect: discard factors, re-enter scoring queue] / (scored \| armed \| running) × [predictionsInvalidated] → voided [side effect: if armed or running, end the Activity and surface `AppError.dataInvalidated`] |
| Terminal States | `completed`, `expired`, `voided` — no transitions out. Rows in a terminal state older than 30 days are purged (R-4.2.2) |
| Invalid Transition | `throw AppError.validationFailed(field: "window.status", reason: "Cannot transition from [X] to [Y]")` — never silently ignored, and never recovered by resetting to `derived` |

### 9.3 Domain Rules

| Rule ID | Component | Content |
|---|---|---|
| **R-1.1.1** | Rule Name | Station Binding by Proximity |
| | Trigger | A Spot transitions `draft → unbound` (coordinate confirmed), or the user taps "Change station" on an existing spot |
| | Pre-cond | Spot latitude ∈ [−90, 90] and longitude ∈ [−180, 180]; the CO-OPS station index (bundled snapshot, refreshed monthly) is loaded. Violated → `AppError.validationFailed(field:reason:)` |
| | Behavior | Compute great-circle distance from the spot to every station in the index that supports `product=predictions`. Sort ascending. Present the nearest 5. Default selection = nearest. If the nearest station is > 40,000 m away, present none and fail. Distance formula: haversine, Earth radius 6,371,008.8 m |
| | Post-cond | Spot.station is non-nil and `distance(spot, station) ≤ 40,000 m`; Spot.status == `active` |
| | Exception | Zero stations within 40 km (non-US coastline, inland) → `AppError.noStationInRange(kilometers: 40)`, spot stays `unbound` and editable, never deleted |
| | Test ID | UT-101 |
| **R-1.1.2** | Rule Name | Forecast Coordinate Truncation (MET Norway TOS) |
| | Trigger | Any write to `Spot.latitude` or `Spot.longitude` |
| | Pre-cond | Coordinates are valid doubles |
| | Behavior | `forecastLatitude = (latitude * 10_000).rounded() / 10_000`; same for longitude. Every MET Norway request uses **only** the truncated pair, formatted with exactly 4 decimal places |
| | Post-cond | No outbound request to `api.met.no` contains a coordinate with more than 4 decimal places |
| | Exception | None. A request with 5+ decimals returns HTTP 403 from MET Norway and is a TOS breach, so this is enforced at the request-builder layer, not at the call site |
| | Test ID | UT-102 |
| **R-1.2.1** | Rule Name | Subordinate Station Capability Degradation |
| | Trigger | Station metadata is fetched or refreshed for a bound station |
| | Pre-cond | Station metadata response parsed successfully |
| | Behavior | If `stationType == .subordinate`, set `supportsContinuousPredictions = false`. For such stations: request `interval=hilo` only; derive the tide curve by monotone cubic interpolation between consecutive extremes for display; mark the Spot Detail curve with a `.footnote` "Interpolated between published extremes". If `.harmonic`, additionally request `interval=6` for the ±12h span around any window being displayed in detail |
| | Post-cond | No request is issued with `interval=6` or `interval=h` for a subordinate station; `TideWindow.midHeightMeters` is populated in both cases |
| | Exception | CO-OPS returns an error body for an unsupported interval → treat as `.subordinate` and retry once with `interval=hilo`; log WARN |
| | Test ID | UT-103 |
| **R-1.2.2** | Rule Name | Mandatory Datum |
| | Trigger | Any CO-OPS water-level or prediction request is built |
| | Pre-cond | Product is a water-level family product (`predictions`, `water_level`, `hourly_height`) |
| | Behavior | Append `datum=MLLW` unconditionally. Store every height in metres (`units=metric`) as the canonical value; convert to feet only at display time when `UserSettings.unitSystem == .imperial` |
| | Post-cond | Every persisted height has `datum == "MLLW"`; every displayed height is accompanied by its unit and "MLLW" (AP-05) |
| | Exception | Great Lakes stations do not support MLLW → use `datum=LWD` and persist `datum == "LWD"`; the displayed datum string follows the persisted value, never a hardcoded "MLLW" |
| | Test ID | UT-104 |
| **R-2.1.1** | Rule Name | Tide Window Derivation |
| | Trigger | A Spot becomes `active`, its rule changes, or its cached extremes are refreshed |
| | Pre-cond | ≥ 2 consecutive `TideExtreme` rows exist for the bound station covering the horizon; `WindowRule` is non-nil. Violated → `AppError.predictionsUnavailable(stationId:)` |
| | Behavior | (1) Order extremes ascending by timestamp. (2) For each consecutive pair `(e1, e2)`, the segment is `rising` if `e2.kind == .high`, `falling` if `e2.kind == .low`. (3) Skip segments whose phase ≠ `rule.stagePhase`, except that `.highSlack` selects the span from `e.timestamp − 60min` to `e.timestamp + 60min` around each `.high` extreme, and `.lowSlack` likewise around each `.low`. (4) For a matched rising/falling segment of duration `D`, the window is `[e1.timestamp + D × rule.stageFractionMin, e1.timestamp + D × rule.stageFractionMax]`. If `rule.lightPreference == .dawn`, the window is only the part of that span between sunrise and sunrise + 3 h at the spot's coordinate. (5) Discard any window shorter than 30 minutes. (6) `midHeightMeters` = monotone cubic interpolation of height at the window midpoint using the four nearest extremes. (7) Emit the window in state `derived` |
| | Post-cond | Every emitted window satisfies `endAt − startAt ≥ 1800s`, lies wholly within the requested horizon, and has a non-nil `midHeightMeters` |
| | Exception | A pair of extremes more than 16 hours apart indicates a gap in the CO-OPS response → skip that segment and log WARN `ERR-TID-002`; do not interpolate across the gap |
| | Test ID | UT-201 |
| **R-2.2.1** | Rule Name | Window Scoring Formula |
| | Trigger | A window enters state `derived` and its forecast samples are available or determined unavailable |
| | Pre-cond | Window has `midHeightMeters`; `WindowRule` is non-nil |
| | Behavior | **T (tide factor):** if `rule.heightMinMeters`/`heightMaxMeters` are both nil, `T = 1.0`. Else if `midHeightMeters` ∈ [min, max], `T = 1.0`. Else `T = max(0, 1 − (distanceOutsideBandMeters / 0.1524))` — i.e. linear falloff to zero across 0.5 ft outside the band. **W (wind factor):** `W = speedFactor × directionFactor`. `maxGust` = max of `windGustMps` (falling back to `windSpeedMps` where gust is null) across all samples overlapping the window, converted to knots. `speedFactor = 1.0` if `maxGust ≤ rule.gustComfortKnots`; `= (rule.gustCutoffKnots − maxGust) / (rule.gustCutoffKnots − rule.gustComfortKnots)` between comfort and cutoff; `= 0.0` at or above cutoff. `meanBearing` = circular mean of `windFromDegrees` across overlapping samples. `directionFactor = 1.0` if `rule.preferredBearingDegrees` is nil, or if the circular difference ≤ `rule.bearingArcDegrees / 2`; `= 0.5` if ≤ `rule.bearingArcDegrees / 2 + 45`; `= 0.0` otherwise. **C (condition factor):** `cloudOK = meanCloudPercent ≤ rule.cloudMaxPercent`; `lightOK = rule.lightPreference == .any`, or the fraction of the window falling in the preferred light period (civil twilight boundaries at the spot's coordinate; for `.dawn`, sunrise to sunrise + 3 h) ≥ 0.5. `C = 1.0` if both, `0.5` if exactly one, `0.0` if neither. **Score** `= round(100 × (0.50 × T + 0.30 × W + 0.20 × C))`, clamped to 0…100 |
| | Post-cond | `score ∈ [0, 100]`; `tideFactor`, `windFactor`, `conditionFactor` all persisted; the same inputs always produce the same score (pure function, no clock read inside the formula — the clock is an injected parameter) |
| | Exception | No sample overlaps the window, but there is one on each side at most 6 h apart (MET Norway's step from about day 3) → score from those two, using the stronger wind, set `confidence = .estimated`, and scale the total by 0.69 so an estimate ranks below every `.go`. The same applies when a sample has no gust: sustained wind cannot show that a gust limit holds. Otherwise no forecast samples → apply R-2.2.3 (Partial Scoring) instead of substituting defaults. Never substitute a "typical" wind value |
| | Test ID | UT-202 |
| **R-2.2.2** | Rule Name | Verdict Banding and Hard Cutoff |
| | Trigger | A score is computed by R-2.2.1 |
| | Pre-cond | `score` is populated |
| | Behavior | If `speedFactor == 0.0` (gust at or above the rule's cutoff), `verdict = .skip` regardless of score — a hard override, because a window the user physically cannot stand in is not a marginal window. If `rule.lightPreference == .dawn` and less than half the window falls between sunrise and sunrise + 3 h, `verdict = .skip` likewise. Otherwise: `score ≥ 70 → .go`; `40 ≤ score < 70 → .marginal`; `score < 40 → .skip`. If `speedFactor < 0.5`, `verdict` is capped at `.marginal`: wind is only 30 of 100 points, so without the cap a perfect tide goes from `.go` straight to `.skip`. If `confidence == .tideOnly`, `verdict` is capped at `.marginal` (never `.go`) |
| | Post-cond | Every window has exactly one verdict; no window with `windFactor == 0.0` carries `.go` or `.marginal` |
| | Exception | None |
| | Test ID | UT-203 |
| **R-2.2.3** | Rule Name | Partial Scoring on Missing Forecast |
| | Trigger | Scoring runs and either no forecast samples overlap the window or bracket it (R-2.2.1 exception), or the window starts beyond the MET Norway forecast horizon |
| | Pre-cond | `midHeightMeters` is available |
| | Behavior | Set `windFactor = 0`, `conditionFactor = 0`, `confidence = .tideOnly`, and `score = round(100 × 0.50 × T)` — the tide term only, un-renormalised, so a tide-only score can never exceed 50 and therefore can never reach the `.go` band. `rationale` prefix is the localized string "Tide only — no wind data" |
| | Post-cond | `score ≤ 50`; `verdict ≤ .marginal`; the row renders with the `colorWarning` partial badge |
| | Exception | None. Renormalising the weights on missing data would let a tide-only window outrank a fully-scored one, which is the failure mode this rule exists to prevent |
| | Test ID | UT-204 |
| **R-2.3.1** | Rule Name | Ranked Ordering |
| | Trigger | The Windows list is rendered or refreshed |
| | Pre-cond | ≥ 1 window in state `scored`, `armed` or `running` with `endAt > .now` |
| | Behavior | Include only windows with `endAt > .now` and `startAt < now + horizon` (R-4.1.2). Sort by: (1) `score` descending; (2) `startAt` ascending; (3) `spot.name` ascending (locale-aware, case-insensitive); (4) `id.uuidString` ascending as a total-order tiebreak. Group visually by calendar day in the spot's station time zone, but the sort is global, not per-day |
| | Post-cond | The ordering is a total order and is stable across renders given identical inputs |
| | Exception | An `armed` or `running` window is pinned to position 1 regardless of score, with a `bolt.horizontal.fill` marker; the remaining windows follow the ordering above |
| | Test ID | UT-205 |
| **R-2.4.1** | Rule Name | Refresh Fan-Out Deadline |
| | Trigger | Pull-to-refresh, app foreground with cache older than its `Expires`, or a scheduled background refresh |
| | Pre-cond | ≥ 1 active spot |
| | Behavior | On the first load, show the saved windows at once, marked by age per R-2.5.2, and replace them when the refresh ends. Run one `TaskGroup` with a task per spot. Each task fetches station predictions (if the cache is older than 7 days or the horizon has advanced) and the forecast (if `now > ForecastSample.expiresAt`): National Weather Service, then MET Norway if that fails. Global deadline **6.0 s**; per-request timeout 4.0 s, 2.5 s for the National Weather Service so that MET Norway still fits. On deadline, cancel outstanding tasks and score every spot with whatever data landed, applying R-2.2.3 where forecast is missing. Requests to CO-OPS are serialised with a **250 ms minimum spacing** between successive calls (CO-OPS explicitly asks clients to space out load) |
| | Post-cond | The list always re-renders within 6.5 s of the trigger; no spot is left in `loading` after the deadline; no more than 4 concurrent MET Norway requests are in flight |
| | Exception | A cancelled task never writes partial data — writes are transactional per spot |
| | Test ID | UT-206 |
| **R-2.5.1** | Rule Name | Forecast Cache Honouring (MET Norway TOS) |
| | Trigger | A MET Norway request is about to be issued for a spot |
| | Pre-cond | A prior `ForecastSample` set exists for that spot |
| | Behavior | If `now < expiresAt`, do not issue the request; serve from cache. If `now ≥ expiresAt`, issue the request with `If-Modified-Since` set to the prior response's `Last-Modified`. On HTTP 304, extend `expiresAt` from the new `Expires` header without rewriting samples. If no `Expires` header is present, default `expiresAt = fetchedAt + 1800 s` |
| | Post-cond | Per-user MET Norway request volume ≤ 30/day at 9 spots refreshed on a normal usage pattern (guardrail metric, Section 7.2) |
| | Exception | A manual pull-to-refresh may bypass the cache **at most once per 10 minutes per spot**; beyond that the refresh returns cached data and the timestamp row shows the true `fetchedAt` |
| | Test ID | UT-207 |
| **R-2.5.2** | Rule Name | Staleness Marking |
| | Trigger | Any window is rendered |
| | Pre-cond | `ForecastSample.fetchedAt` exists for the window |
| | Behavior | If `now − fetchedAt > 3 h`, set `confidence = .stale` and render the `colorWarning` staleness banner with the exact fetch time. If `now − fetchedAt > 12 h`, additionally re-cap verdict at `.marginal` |
| | Post-cond | No `.go` verdict is ever displayed from forecast data older than 12 h |
| | Exception | Tide predictions do not stale by this rule — they are valid for years; only forecast-derived factors stale |
| | Test ID | UT-208 |
| **R-3.1.1** | Rule Name | Single Armed Window |
| | Trigger | The user taps "Arm Window" |
| | Pre-cond | Entitlement is `.pro`; no other window is `armed` or `running`; `endAt > .now`; `ActivityAuthorizationInfo().areActivitiesEnabled == true`. Violated → `AppError.entitlementRequired(feature:)`, `AppError.windowAlreadyArmed(spotName:)`, or `AppError.liveActivityUnavailable(reason:)` |
| | Behavior | Transition the window to `armed`. Compute `activityStart = max(now, startAt − UserSettings.armLeadMinutes × 60)` and `activityEnd = endAt`. If `activityEnd − activityStart > 8 h`, set `activityStart = activityEnd − 8 h`. Request `Activity.request(...)` with `staleDate = endAt + 15 min` |
| | Post-cond | Exactly one `Activity<TideWindowAttributes>` exists; exactly one window in the store is `armed` or `running` |
| | Exception | The user arms a second window → present a confirmation dialog offering to replace the first; on confirm, disarm the first (ending its Activity `.immediate`) then arm the second, in that order, never overlapping |
| | Test ID | UT-301 |
| **R-3.1.2** | Rule Name | Live Activity Duration Cap and Forced End (HIG-01) |
| | Trigger | An Activity is running |
| | Pre-cond | Activity exists |
| | Behavior | The Activity's total lifetime never exceeds 8 hours (enforced at request time by R-3.1.1). At `endAt`, call `Activity.end(content:dismissalPolicy: .after(endAt + 15 min))` so the final state is briefly readable, then it is removed. If the app is terminated, the `staleDate` causes the system to render the stale presentation rather than a wrong countdown |
| | Post-cond | No Activity persists more than 15 minutes past its window's `endAt`; no Activity exceeds 8 h of lifetime |
| | Exception | The user disarms mid-window → `.immediate` dismissal, no 15-minute tail |
| | Test ID | UT-302 |
| **R-3.2.1** | Rule Name | Notification Scope Restriction (AP-06) |
| | Trigger | Any code path that would schedule a `UNNotificationRequest` |
| | Pre-cond | — |
| | Behavior | Exactly one notification category exists in the app: `WINDOW_LEAD`, scheduled only at arm time, only for the armed window, only at `startAt − armLeadMinutes`. No other notification may be constructed. Notification permission is requested only at the moment of the first arm, never at launch, and is preceded by a pre-prompt sheet |
| | Post-cond | `UNUserNotificationCenter.getPendingNotificationRequests` returns at most 1 request at any time |
| | Exception | None. Any additional notification type is a P0 defect (Section 7.2 guardrail), not a feature request |
| | Test ID | UT-303 |
| **R-4.1.1** | Rule Name | Free Tier Spot Cap |
| | Trigger | The user attempts to save a new spot |
| | Pre-cond | Entitlement resolved (cached value acceptable within 24 h) |
| | Behavior | If entitlement is `.free` and the count of spots with `status ∈ {unbound, active}` is ≥ 3, block the save and route to the paywall with the reason string "Free includes 3 spots". If `.pro`, unlimited |
| | Post-cond | A free user never holds more than 3 non-archived spots |
| | Exception | If entitlement cannot be resolved (StoreKit unreachable), fall back to the last cached entitlement; if none was ever cached, treat as `.free` |
| | Test ID | UT-401 |
| **R-4.1.2** | Rule Name | Planning Horizon by Tier and by API Limit |
| | Trigger | Windows are derived for a spot |
| | Pre-cond | Station bound |
| | Behavior | Free tier horizon = **7 days**. Pro tier horizon = user-selected, up to **10 years** — the CO-OPS documented cap for high/low predictions. Regardless of tier, any window starting beyond the MET Norway forecast horizon is scored under R-2.2.3 as `.tideOnly`. Continuous (`interval=6`) prediction requests, used only for harmonic-station detail curves, are capped at **1 year** ahead per the CO-OPS limit and are requested only for a ±12 h span |
| | Post-cond | No request exceeds a documented CO-OPS data-length limit; no `.go` verdict exists beyond the forecast horizon |
| | Exception | CO-OPS returns an error for a request past its cap → surface `AppError.predictionHorizonExceeded(maximumDays:)` and clamp the user's horizon selection to the documented maximum |
| | Test ID | UT-402 |
| **R-4.1.3** | Rule Name | Downgrade Preserves Data |
| | Trigger | Entitlement transitions `.pro → .free` (expiry, cancellation, refund) |
| | Pre-cond | — |
| | Behavior | Archive all but the 3 most recently used spots (by `updatedAt` descending) — never delete. Custom rules are retained on disk and shown read-only with a "Pro" lock. Horizon clamps to 7 days. Any armed window is disarmed and its Activity ended `.immediate` |
| | Post-cond | Zero user-authored data is destroyed by a downgrade; re-subscribing restores access with no re-entry |
| | Exception | None |
| | Test ID | UT-403 |
| **R-4.2.1** | Rule Name | Mandatory Attribution Display |
| | Trigger | Any screen renders data derived from MET Norway or Overpass |
| | Pre-cond | — |
| | Behavior | The Settings screen carries a permanently visible "Data sources" section naming NOAA CO-OPS, the National Weather Service (with a statement that it does not endorse the app), MET Norway (with the CC BY 4.0 licence link) and OpenStreetMap (with the ODbL link). Additionally, the Spot Detail footer renders a `.caption2` attribution line naming whichever sources contributed to what is on screen, and the Access Points list renders the OSM attribution inline |
| | Post-cond | No screen displays MET Norway or Overpass data without a licence-compliant attribution reachable without leaving that screen |
| | Exception | The Live Activity and widget presentations are exempt from inline attribution due to space; attribution is carried by the app they open into. This is a deliberate interpretation and is logged as Q-006 for legal review |
| | Test ID | UT-404 |
| **R-4.2.2** | Rule Name | Local Data Retention |
| | Trigger | App launch, at most once per 24 h |
| | Pre-cond | — |
| | Behavior | Delete `TideWindow` rows in a terminal state with `endAt < now − 30 days`, and their cascaded `ForecastSample` rows. Delete `TideExtreme` rows with `timestamp < now − 7 days`. `WindowOutcome` rows are retained indefinitely — they are the user's own record and feed rule refinement. `AccessPoint` rows refresh if `fetchedAt < now − 90 days` |
| | Post-cond | On-device store stays below the Section 20.5 per-user data ceiling |
| | Exception | If a purge would delete the only data backing a currently-visible window, it is deferred to the next launch |
| | Test ID | UT-405 |

### 9.4 Error Taxonomy

| Code | Trigger | AppError case + User Message (final) + Recovery Action | Log | Gate |
|---|---|---|---|---|
| ERR-NET-001 | No connectivity (`NWPath.status != .satisfied`) | `.networkUnavailable` / Msg: "No network connection. Showing your last saved windows." / Recovery: `colorWarning` offline banner pinned above the list + Retry button; cached windows remain interactive | INFO | G-06 |
| ERR-NET-002 | Request timeout (> 4 s per request) | `.requestTimedOut(service:)` / Msg: "The tide service didn't respond in time." / Recovery: Retry button + `AppMotion.errorShake` on the banner + `notification(.error)` haptic | WARN | G-06 |
| ERR-TID-001 | CO-OPS returns an error body, or HTTP ≥ 400 | `.predictionsUnavailable(stationId:)` / Msg: "NOAA has no predictions for [station name] right now." / Recovery: "Pick another station" → `.stationPicker(spotId:)`; the spot's existing cached windows stay visible marked stale | ERROR | G-06 |
| ERR-TID-002 | Gap > 16 h between consecutive extremes in a response | `.predictionGap(stationId:from:to:)` / Msg: "Some predictions are missing for this station." / Recovery: affected day rendered as an inline gap row with "Missing data" and a Retry; adjacent days remain scored | WARN | G-06 |
| ERR-TID-003 | Requested span exceeds a documented CO-OPS data-length limit | `.predictionHorizonExceeded(maximumDays:)` / Msg: "NOAA publishes tide predictions up to 10 years ahead. Showing the maximum." / Recovery: horizon slider clamps to the maximum and the value animates to the clamp with `AppMotion.verdictReveal` | WARN | G-06 |
| ERR-GEO-001 | No CO-OPS prediction station within 40 km | `.noStationInRange(kilometers:)` / Msg: "No NOAA tide station within 40 km of this spot. TideWindow covers the US coast and the Great Lakes." / Recovery: "Move the pin" returns to the map with the pin editable; the spot is kept in `unbound`, never discarded | WARN | G-06 |
| ERR-GEO-002 | Location permission denied or restricted | `.locationPermissionDenied` / Msg: "Location is off, so we can't centre the map on you. You can still search or drop a pin." / Recovery: map centres on the last-used spot or the continental US; a secondary "Open Settings" button appears once, not repeatedly | INFO | G-06 |
| ERR-FCT-001 | MET Norway returns HTTP 403 | `.forecastRejected(reason:)` / Msg: "Wind data is unavailable right now. Showing tide-only scores." / Recovery: all affected windows re-score under R-2.2.3 and display the partial badge; a diagnostic is logged with the outbound User-Agent and coordinate precision, because 403 from this service means our own request was non-compliant | ERROR | G-06 |
| ERR-FCT-002 | MET Norway returns HTTP 429, or no samples overlap the window | `.forecastUnavailable` / Msg: "Wind data is unavailable right now. Showing tide-only scores." / Recovery: same as ERR-FCT-001; next automatic retry deferred to `Retry-After` or 30 min, whichever is longer | WARN | G-06 |
| ERR-OSM-001 | Overpass rate-limited, times out, or returns a runtime error | `.accessPointsUnavailable` / Msg: "Couldn't load parking and access points." / Recovery: the Access Points section renders an inline `ErrorStateView` with Retry; **the rest of Spot Detail is unaffected** — access points are never on the critical path | INFO | G-06 |
| ERR-VAL-001 | Required field empty or out of range in the Rule Editor | `.validationFailed(field:reason:)` / Msg: "Enter a gust cutoff above the comfort limit." / Recovery: scroll to field + `colorWarning` border + `AppMotion.errorShake` on the field + focus returned to it | INFO | G-07 |
| ERR-LIV-001 | `areActivitiesEnabled == false`, or `Activity.request` throws | `.liveActivityUnavailable(reason:)` / Msg: "Live Activities are turned off for TideWindow." / Recovery: the window still arms (state `armed`) and the lead notification still schedules; a one-time inline row offers "Open Settings" | WARN | G-06 |
| ERR-LIV-002 | User attempts to arm a second window | `.windowAlreadyArmed(spotName:)` / Msg: "[Spot name] is already armed." / Recovery: `.confirmationDialog` with "Replace armed window" (default) and "Keep [spot name]" (cancel) | INFO | G-07 |
| ERR-SUB-001 | Entitlement required for a Pro-gated action | `.entitlementRequired(feature:)` / Msg: "Custom rules are part of TideWindow Pro." / Recovery: `.sheet(.large)` → `.paywall(context:)` with the triggering feature named at the top | INFO | G-06 |
| ERR-SUB-002 | StoreKit purchase fails or is unverified | `.purchaseFailed(underlying:)` / Msg: "That purchase didn't go through. You haven't been charged." / Recovery: Retry + "Restore Purchases"; the paywall stays open and retains the selected plan | ERROR | G-06 |
| ERR-SYN-001 | CloudKit sync conflict on a Spot or WindowRule | `.syncConflict(entityId:)` / Msg: "This spot was changed on another device." / Recovery: present both versions side by side with the differing fields highlighted; the user picks one; no silent last-write-wins | WARN | G-06 |
| ERR-DAT-001 | Cached predictions invalidated (station changed, datum changed, rule deleted) while a window is armed | `.dataInvalidated(reason:)` / Msg: "The predictions behind your armed window changed. It's been disarmed." / Recovery: Activity ended `.immediate`; the spot re-scores and the new top window is highlighted, not auto-armed | WARN | G-06 |

## Section 10 — DATA MODEL (SwiftData)

> Code-ready schema. Fields match Section 9.1 entities 100%. Heights are canonically metres; speeds canonically m/s from MET Norway and converted to knots inside the scoring engine.

> ⚠️ NEVER LOG combos are declared per model below and enforced by `AppLogger`, which accepts only `OSLogPrivacy.private` for any coordinate value.

### 10.1 @Model Definitions

```swift
enum SpotStatus: String, Codable, CaseIterable { case draft, unbound, active, archived }
enum StationType: String, Codable { case harmonic, subordinate }
enum ExtremeKind: String, Codable { case high, low }
enum StagePhase: String, Codable, CaseIterable { case rising, falling, highSlack, lowSlack }
enum LightPreference: String, Codable, CaseIterable { case day, night, any }
enum WindowStatus: String, Codable { case derived, scored, armed, running, completed, expired, voided }
enum Verdict: String, Codable { case go, marginal, skip }
enum WindowConfidence: String, Codable { case full, tideOnly, stale }
enum AccessKind: String, Codable { case parking, slipway, pier, footpath }
enum Assessment: String, Codable { case betterThanScored, asScored, worseThanScored }
enum UnitSystem: String, Codable { case metric, imperial }

@Model
final class Spot: Identifiable {
  @Attribute(.unique) var id: UUID              // PK — security: public
  var name: String                              // required, 1...40 — security: public
  @Attribute(.allowsCloudEncryption) var latitude: Double    // security: PII-sensitive
  @Attribute(.allowsCloudEncryption) var longitude: Double   // security: PII-sensitive
  @Attribute(.allowsCloudEncryption) var forecastLatitude: Double   // R-1.1.2, 4 dp
  @Attribute(.allowsCloudEncryption) var forecastLongitude: Double  // R-1.1.2, 4 dp
  var statusRaw: String                         // SpotStatus — see 9.2
  var createdAt: Date                           // default .now — security: public
  var updatedAt: Date                           // security: public
  var sortIndex: Int                            // security: public

  @Relationship(deleteRule: .nullify) var station: Station?
  @Relationship(deleteRule: .cascade) var rule: WindowRule?
  @Relationship(deleteRule: .cascade, inverse: \AccessPoint.spot) var accessPoints: [AccessPoint] = []
  @Relationship(deleteRule: .cascade, inverse: \TideWindow.spot) var windows: [TideWindow] = []

  // NEVER LOG: latitude+longitude together; name+coordinates together;
  //            any request URL built from latitude/longitude
}

@Model
final class Station: Identifiable {
  @Attribute(.unique) var id: String            // CO-OPS 7-char station ID — security: public
  var name: String                              // security: public
  var latitude: Double                          // public station location — security: public
  var longitude: Double                         // security: public
  var stationTypeRaw: String                    // StationType — R-1.2.1
  var datum: String                             // "MLLW" or "LWD" (Great Lakes) — R-1.2.2
  var timeZoneIdentifier: String                // security: public
  var lastMetadataFetch: Date                   // security: public

  @Relationship(deleteRule: .cascade, inverse: \TideExtreme.station) var extremes: [TideExtreme] = []

  var supportsContinuousPredictions: Bool { stationTypeRaw == StationType.harmonic.rawValue }
}

@Model
final class TideExtreme: Identifiable {
  @Attribute(.unique) var id: UUID              // PK — security: public
  var timestamp: Date                           // UTC — security: public
  var heightMeters: Double                      // above station datum — security: public
  var kindRaw: String                           // ExtremeKind — security: public
  var datum: String                             // copied from Station — AP-05
  var fetchedAt: Date                           // security: public
  @Relationship(deleteRule: .nullify) var station: Station?
}

@Model
final class WindowRule: Identifiable {
  @Attribute(.unique) var id: UUID              // PK — security: public
  var name: String                              // 1...30 — security: public
  var presetKey: String?                        // nil when custom — security: public
  var stagePhaseRaw: String                     // StagePhase — R-2.1.1
  var stageFractionMin: Double                  // 0.0...1.0
  var stageFractionMax: Double                  // 0.0...1.0, > min
  var heightMinMeters: Double?                  // nil = unconstrained
  var heightMaxMeters: Double?                  // nil = unconstrained
  var gustComfortKnots: Double                  // 0...60 — R-2.2.1
  var gustCutoffKnots: Double                   // > comfort, <= 80 — R-2.2.2 hard cutoff
  var preferredBearingDegrees: Double?          // 0...359, nil = any
  var bearingArcDegrees: Double                 // 0...180, default 45
  var cloudMaxPercent: Double                   // 0...100, default 100
  var lightPreferenceRaw: String                // LightPreference
  var isCustom: Bool                            // Pro gate — R-4.1.1
  @Relationship(deleteRule: .nullify) var spot: Spot?
}

@Model
final class TideWindow: Identifiable {
  @Attribute(.unique) var id: UUID              // PK — security: public
  var startAt: Date                             // UTC — security: public
  var endAt: Date                               // UTC, > startAt
  var midHeightMeters: Double                   // R-2.1.1 step 6
  var score: Int                                // 0...100 — R-2.2.1
  var verdictRaw: String                        // Verdict — R-2.2.2
  var confidenceRaw: String                     // WindowConfidence — R-2.2.3 / R-2.5.2
  var statusRaw: String                         // WindowStatus — see 9.2
  var tideFactor: Double                        // 0.0...1.0
  var windFactor: Double                        // 0.0...1.0
  var conditionFactor: Double                   // 0.0...1.0
  var rationale: String                         // generated, <= 90 chars, localized
  var scoredAt: Date

  @Relationship(deleteRule: .nullify) var spot: Spot?
  @Relationship(deleteRule: .cascade, inverse: \ForecastSample.window) var samples: [ForecastSample] = []
  @Relationship(deleteRule: .cascade, inverse: \WindowOutcome.window) var outcome: WindowOutcome?
}

@Model
final class ForecastSample: Identifiable {
  @Attribute(.unique) var id: UUID              // PK — security: public
  var validAt: Date                             // UTC — security: public
  var windSpeedMps: Double                      // security: public
  var windGustMps: Double?                      // nullable — MET Norway omits at some steps
  var windFromDegrees: Double                   // 0...359
  var cloudAreaFractionPercent: Double          // 0...100
  var airTemperatureCelsius: Double?
  var expiresAt: Date                           // from HTTP Expires — R-2.5.1
  var fetchedAt: Date                           // R-2.5.2
  @Relationship(deleteRule: .nullify) var window: TideWindow?
}

@Model
final class AccessPoint: Identifiable {
  @Attribute(.unique) var id: String            // "node/123456" — OSM element identity
  var kindRaw: String                           // AccessKind
  var name: String?                             // many OSM elements are unnamed
  @Attribute(.allowsCloudEncryption) var latitude: Double   // co-located with a private spot
  @Attribute(.allowsCloudEncryption) var longitude: Double
  var distanceMeters: Double
  var attribution: String                       // "© OpenStreetMap contributors, ODbL" — R-4.2.1
  var fetchedAt: Date
  @Relationship(deleteRule: .nullify) var spot: Spot?

  // NEVER LOG: latitude+longitude
}

@Model
final class WindowOutcome: Identifiable {
  @Attribute(.unique) var id: UUID
  var respondedAt: Date
  var attended: Bool
  var assessmentRaw: String?                    // Assessment, nil if not attended
  var scoreAtArm: Int                           // immutable snapshot for calibration
  @Relationship(deleteRule: .nullify) var window: TideWindow?
}

@Model
final class UserSettings: Identifiable {
  @Attribute(.unique) var id: UUID              // single row
  var unitSystemRaw: String                     // UnitSystem
  var armLeadMinutes: Int                       // 0...180, default 60 — R-3.1.1
  var horizonDays: Int                          // 7 (free) ... 3650 (pro) — R-4.1.2
  var hasCompletedOnboarding: Bool
  var analyticsOptIn: Bool                      // default false — opt-in, never opt-out
  var lastEntitlementCheck: Date
}
```

### 10.2 KeychainKey Enum

> ⚠️ Every Keychain access MUST use a `KeychainKey` case. Raw string literals = FORBIDDEN throughout the codebase. **Note:** none of the three data services uses an API key — all are key-free — so the Keychain here protects entitlement state and experiment assignment, not credentials.

```swift
enum KeychainKey: String {
  case cachedEntitlement     = "com.tidewindow.entitlement"       // "free" | "pro" + expiry
  case entitlementCheckedAt  = "com.tidewindow.entitlementCheckedAt"
  case experimentAssignments = "com.tidewindow.experiments"       // survives reinstall — S21.3
  case installIdentifier     = "com.tidewindow.installId"         // rotating, non-advertising
  // Add ALL keys here — NEVER use raw strings elsewhere
}
```

## Section 11 — FUNCTIONAL REQUIREMENTS

| Priority | Definition |
|---|---|
| P0 | MVP blocking — must ship. App cannot release if any P0 AC fails. |
| P1 | Important — should ship in V1 if capacity allows. |
| P2 | Nice-to-have — does not block release. |
| P3 | Future — roadmap item, not in V1 scope. |

> Gate G-07: Every P0 feature has ACs for all 12 edge cases: EMPTY_STATE │ OFFLINE │ BOUNDARY │ CONCURRENT │ PERMISSION │ ERROR_RECOVERY │ ANIMATION │ MEMORY_PRESSURE │ UNSAVED_CHANGES │ INTERRUPTED_FLOW │ DEEP_LINK │ RTL_LAYOUT

### EPIC [E01] — SPOTS & STATIONS

| Epic Field | Content |
|---|---|
| Epic Goal | The user can turn a place they actually go into a scored object. Tied to O2 (setup short enough to reach a real scored window in one sitting) and drives KR2.1 and KR2.2. |
| Epic KPI | Median install → first bound spot < 60 s; station-binding success rate > 95% for coordinates on the US coast or Great Lakes |
| Domain Rules | R-1.1.1 Station Binding by Proximity │ R-1.1.2 Forecast Coordinate Truncation │ R-1.2.1 Subordinate Station Capability Degradation │ R-1.2.2 Mandatory Datum │ R-4.1.1 Free Tier Spot Cap |

#### Feature [E01-F01] — Spot Capture & Station Binding

| Field | Content | Priority | Effort |
|---|---|---|---|
| User Story | As a Window Chaser, I want to drop a pin on the water I actually fish and have it bind to the right NOAA station, so that every prediction I see afterwards is for a station I chose and can name. | 🔴 P0 | L |
| Context | Entry from onboarding step 1 (first launch) or the "+" button on the Spots tab. Three steps: place the pin → confirm the station → choose a rule preset. Enforced by R-1.1.1, R-1.1.2, R-1.2.1, R-4.1.1. |
| Domain Rule Ref | R-1.1.1 → enforced in `AddSpotViewModel.bindStation()` / `AppError.noStationInRange(kilometers:)` on failure. R-1.1.2 → enforced in `ForecastRequestBuilder.init` (request layer, not call site). R-4.1.1 → enforced in `AddSpotViewModel.save()` / `AppError.entitlementRequired(feature:)` |
| API Contract | `GET https://api.tidesandcurrents.noaa.gov/mdapi/prod/webapi/stations.json?type=tidepredictions` — auth required: NO. Used to refresh the bundled station index; not called during the add-spot flow itself (index is local, so binding works offline). Access points fetched separately by E01-F02. |
| Acceptance Criteria | **AC1** [UT-F101-01] P0 Edge: EMPTY_STATE — *Given* the app has zero saved spots and the Spots tab is open, *When* the tab renders, *Then* `EmptyStateView` shows SF Symbol `mappin.and.ellipse` at 44pt in `colorTextSecondary`, headline "No spots yet", body "Add the water you actually fish. TideWindow scores it against your rules.", and a single `PrimaryButtonStyle` CTA "Add a Spot" [+ `AppMotion.screenEnter` on appear; no haptic]. **AC2** [UT-F101-02] P0 Edge: OFFLINE — *Given* `NWPath.status == .unsatisfied` and the user has placed a pin at 37.8199, −122.4783, *When* they tap "Next", *Then* station binding completes from the bundled local index and step 2 shows "Point Bonita, CA (9414815) · 4.1 km" with no network call, and a `colorWarning` banner reads "Offline — predictions will load when you're back online" [+ banner enters with `AppMotion.screenEnter`]. **AC3** [UT-F101-03] P0 Edge: BOUNDARY — *Given* a pin placed exactly 40,000 m from the nearest prediction station, *When* the user taps "Next", *Then* the station binds successfully (≤ is inclusive); *And Given* a pin at 40,001 m, *Then* `AppError.noStationInRange(kilometers: 40)` is shown with copy "No NOAA tide station within 40 km of this spot. TideWindow covers the US coast and the Great Lakes." and the primary action is "Move the pin" [+ `AppMotion.errorShake` on the card, `notification(.error)` haptic]. **AC4** [UT-F101-04] P0 Edge: CONCURRENT — *Given* the user taps "Next" twice within 100 ms on step 2, *When* both taps are delivered, *Then* exactly one `Spot` row is written, the button is `.disabled(isSubmitting)` from the first tap, and no duplicate appears in the Spots list. **AC5** [UT-F101-05] P0 Edge: PERMISSION — *Given* `CLAuthorizationStatus == .denied`, *When* step 1 opens, *Then* the map centres on the last-used spot (or the continental US if none), the "Use my location" button is hidden entirely rather than shown-and-failing, search and manual pin placement remain fully functional, and `AppError.locationPermissionDenied` copy appears once as an inline `.footnote`, never as an alert. **AC6** [UT-F101-06] P0 Edge: ERROR_RECOVERY — *Given* the station metadata refresh returned HTTP 503 when the user last opened the app, *When* they add a spot, *Then* binding still succeeds from the stale bundled index, the station chip carries a `colorWarning` dot, and tapping it shows "Station list last checked [date]" with a Retry [+ `AppMotion.errorShake` only if Retry itself fails]. **AC7** [UT-F101-07] P0 Edge: ANIMATION — *Given* `accessibilityReduceMotion == true`, *When* the user advances from step 1 to step 2, *Then* the transition uses an opacity crossfade at `AppDuration.fast` instead of `AppMotion.screenEnter`, the map pin drop is instant with no spring, and no motion is described as "disabled" anywhere in the implementation. **AC8** [UT-F101-08] P0 Edge: MEMORY_PRESSURE — *Given* `UIApplication.didReceiveMemoryWarningNotification` fires while the map is open with 40 annotation views, *When* the notification is handled, *Then* the map's tile cache and all off-screen annotation views are released, the placed pin's coordinate is preserved in `@State`, the app does not crash, and returning to step 1 re-renders the pin at the identical coordinate. **AC9** [UT-F101-09] P0 Edge: UNSAVED_CHANGES — *Given* the user has placed a pin and typed a name on step 1, *When* they swipe down to dismiss the sheet, *Then* `.interactiveDismissDisabled(isDirty)` blocks it and a `.confirmationDialog` appears with title "Discard this spot?", destructive "Discard" and cancel "Keep Editing" [+ `notification(.warning)` haptic]. **AC10** [UT-F101-10] P0 Edge: INTERRUPTED_FLOW — *Given* the user is on step 2 with a station selected, *When* the app is backgrounded for 20 minutes and returns to foreground, *Then* the flow resumes at step 2 with the same station selected and the same pin, restored from `@SceneStorage`, and no network refresh is silently triggered on return. **AC11** [UT-F101-11] P0 Edge: DEEP_LINK — *Given* the app is not running, *When* `tidewindow://spot/add?lat=41.3654&lon=-70.5153` is opened, *Then* the app cold-launches to `.addSpot(prefill:)` with the pin already placed at the truncated 4-dp coordinate, step 1 is the active step, and if onboarding has not been completed the deep link is queued and executed immediately after onboarding rather than dropped. **AC12** [UT-F101-12] P0 Edge: RTL_LAYOUT — *Given* the device locale is `ar` (Arabic), *When* the add-spot flow renders, *Then* the step indicator, the "Next" button and the station distance row all mirror to right-to-left, the `chevron.right` progression symbol flips to `chevron.left` via `.imageScale` with `.flipsForRightToLeftLayoutDirection`, numerals render in the locale's numbering system, and the map itself does not mirror (maps are geographic, not directional). | | |
| UI Spec | Element / Component / Behavior / Animation / Haptic — [Map pin] / `MapSpotPicker` / draggable, snaps to nearest water on release / `AppSpring.card` / `impact(.light)` on drop — [Station row] / `StationRow` / selectable, shows name + ID + distance in `.footnote` monospaced digits / `AppMotion.listItemAppear` / `impact(.light)` on select — [Next] / `PrimaryButtonStyle` / advances step, disabled while binding / `AppMotion.buttonPress` / `impact(.light)` — [Step indicator] / `StepDots` / 3 dots, `.footnote`, filled = current / none / none |
| Figma | None — this project is spec-driven from Section 0.5 + Section 15. Implementation reads those sections directly. |
| Dependencies | Bundled CO-OPS station index (build-time artifact, refreshed monthly by a script) → tracked in Section 24.2 |

#### Feature [E01-F02] — Access Point Discovery

| Field | Content | Priority | Effort |
|---|---|---|---|
| User Story | As a Weekend Provisioner, I want to see where I can park and where the ramp is near a spot, so that I don't arrive and discover there is nowhere to leave the car. | 🟡 P1 | M |
| Context | Runs once when a spot becomes `active`, and refreshes if `AccessPoint.fetchedAt` is older than 90 days (R-4.2.2). Never on the critical path — a failure here degrades one section of Spot Detail and nothing else (ERR-OSM-001). |
| Domain Rule Ref | R-4.2.1 Mandatory Attribution → enforced in `AccessPointSection` / `AppError.accessPointsUnavailable` on failure |
| API Contract | `POST https://overpass-api.de/api/interpreter` — auth required: NO. Overpass QL body querying `amenity=parking`, `leisure=slipway`, `man_made=pier`, `highway=footway` within `around:1500` of the spot. Response ODbL. Public instances apply per-IP slot-based load shedding; guideline ceiling ~10,000 requests/day per client. |
| Acceptance Criteria | AC1 [UT-F102-01] P1 EMPTY_STATE — no elements returned → inline `EmptyStateView` with `parkingsign` symbol, headline "No mapped access points", body "OpenStreetMap has nothing tagged near here yet." AC2 [UT-F102-02] P1 OFFLINE — cached access points render with their `fetchedAt` date; no request attempted. AC3 [UT-F102-03] P1 ERROR_RECOVERY — Overpass returns a rate-limit runtime error → `ErrorStateView` inline with Retry, backoff 60 s, rest of Spot Detail unaffected. AC4 [UT-F102-04] P1 BOUNDARY — more than 50 elements returned → the 20 nearest are persisted, sorted by `distanceMeters`, and a `.footnote` reads "20 nearest shown". AC5 [UT-F102-05] P1 ATTRIBUTION — the section always renders "© OpenStreetMap contributors, ODbL" as a `.caption2` footer, present even in the empty and error states. |
| UI Spec | [Access row] / `AccessPointRow` / tap opens Apple Maps directions / `AppMotion.listItemAppear` / `impact(.light)`; [Attribution] / `.caption2` in `colorTextSecondary` / static / none / none |
| Figma | None — spec-driven |
| Dependencies | Overpass public instance availability → Section 24.2 |

### EPIC [E02] — WINDOW INTELLIGENCE

| Epic Field | Content |
|---|---|
| Epic Goal | Turn three unrelated data sources into one ranked verdict the user can act on in ten seconds. Tied to O1 and drives KR1.1, KR1.2, KR1.3. |
| Epic KPI | Median `app_opened` → decision (arm or background) < 10 s; false-GO rate < 15% |
| Domain Rules | R-2.1.1 Derivation │ R-2.2.1 Scoring │ R-2.2.2 Verdict Banding │ R-2.2.3 Partial Scoring │ R-2.3.1 Ranked Ordering │ R-2.4.1 Fan-Out Deadline │ R-2.5.1 Cache Honouring │ R-2.5.2 Staleness │ R-4.1.2 Horizon |

#### Feature [E02-F01] — Tide Window Derivation

| Field | Content | Priority | Effort |
|---|---|---|---|
| User Story | As a Window Chaser, I want the app to turn published high/low times into the actual spans that match my stage rule, so that I never have to interpolate "the last two hours of the ebb" in my head again. | 🔴 P0 | L |
| Context | Runs when a spot becomes active, when its rule changes, or when the extremes cache is refreshed. Pure Domain-layer computation over `TideExtreme` rows; no network inside the derivation itself. |
| Domain Rule Ref | R-2.1.1 → `WindowDerivationUseCase.derive(extremes:rule:horizon:)` / `AppError.predictionsUnavailable(stationId:)` on failure; R-1.2.1 governs which interval was requested; R-4.1.2 governs the horizon |
| API Contract | `GET https://api.tidesandcurrents.noaa.gov/api/prod/datagetter?station={id}&product=predictions&interval=hilo&datum=MLLW&units=metric&time_zone=gmt&format=json&begin_date={yyyyMMdd}&end_date={yyyyMMdd}&application=TideWindow_iOS` — auth required: NO. High/low predictions documented to 10 years ahead. Harmonic stations only, for detail curves: same URL with `interval=6`, capped at 1 year ahead and requested only for a ±12 h span. |
| Acceptance Criteria | **AC1** [UT-F201-01] P0 Edge: EMPTY_STATE — *Given* a spot whose station returned zero extremes for the horizon, *When* the Windows list renders, *Then* that spot contributes no rows, an inline `EmptyStateView` for that spot reads headline "No predictions for [station name]" with CTA "Pick another station", and other spots' windows render normally. **AC2** [UT-F201-02] P0 Edge: OFFLINE — *Given* cached extremes covering the next 4 days and no connectivity, *When* the user opens the app, *Then* windows are derived from cache for all 4 days, the offline banner appears, and days 5–7 render a single "Offline — more days when you're back online" row rather than empty rows. **AC3** [UT-F201-03] P0 Edge: BOUNDARY — *Given* a rule with `stageFractionMin = 0.0` and `stageFractionMax = 1.0` on a falling segment lasting exactly 30 minutes, *When* derivation runs, *Then* the window IS emitted (≥ 1800 s is inclusive); *And Given* a segment lasting 29 minutes 59 seconds, *Then* no window is emitted and no error is raised. **AC4** [UT-F201-04] P0 Edge: CONCURRENT — *Given* a refresh is in flight for spot A, *When* the user edits spot A's rule, *Then* the in-flight derivation is cancelled via `Task.cancel()`, no partial window rows are written, and exactly one derivation completes using the new rule. **AC5** [UT-F201-05] P0 Edge: PERMISSION — *Given* the user has never granted location permission, *When* derivation runs, *Then* it completes normally for every saved spot, because derivation depends only on stored spot coordinates and never on `CLLocationManager`. **AC6** [UT-F201-06] P0 Edge: ERROR_RECOVERY — *Given* CO-OPS returns `{"error":{"message":"..."}}` for a station, *When* the response is parsed, *Then* `AppError.predictionsUnavailable(stationId:)` is surfaced with the exact copy from ERR-TID-001, previously cached windows for that spot remain visible marked `.stale`, and a Retry re-issues exactly one request [+ `AppMotion.errorShake` on the spot's card, `notification(.error)` haptic]. **AC7** [UT-F201-07] P0 Edge: ANIMATION — *Given* `accessibilityReduceMotion == true`, *When* newly derived windows are inserted into the list, *Then* all rows appear simultaneously at t=0 with no stagger, replacing `AppMotion.listItemAppear`, and the `TideSkeletonView` shimmer is replaced by a static `colorSkeleton` fill with no looping animation. **AC8** [UT-F201-08] P0 Edge: MEMORY_PRESSURE — *Given* 9 spots each with a 10-year horizon and a memory warning fires, *When* the warning is handled, *Then* `TideExtreme` rows outside now±14 days are released from the in-memory context (they remain on disk), derived windows outside now±7 days are dropped from the view model, peak memory returns below 150 MB on iPhone 12, and no crash occurs. **AC9** [UT-F201-09] P0 Edge: UNSAVED_CHANGES — *Given* the Rule Editor is open with unsaved threshold changes and a background refresh completes, *When* the refresh writes new windows, *Then* the editor's live preview recomputes against the *unsaved* draft rule, the saved rule on disk is untouched, and dismissing the editor without saving leaves the persisted windows scored by the original rule. **AC10** [UT-F201-10] P0 Edge: INTERRUPTED_FLOW — *Given* derivation is running for 9 spots, *When* the app is backgrounded, *Then* the `TaskGroup` is cancelled at the next suspension point, spots already written keep their windows, un-derived spots stay in their prior state, and on foreground the derivation restarts only for spots whose data is older than their `Expires`. **AC11** [UT-F201-11] P0 Edge: DEEP_LINK — *Given* the app is not running, *When* `tidewindow://spot/{uuid}` is opened, *Then* the app cold-launches to `.spotDetail(spotId:)`, derives that spot's windows first (ahead of the global refresh) so the screen paints with real data, and shows `TideSkeletonView` for no more than the 6 s deadline before falling back to cached or empty state. **AC12** [UT-F201-12] P0 Edge: RTL_LAYOUT — *Given* the device locale is `ar`, *When* a window row renders, *Then* the time range reads right-to-left with the earlier time on the right, the tide direction symbol `arrow.down.right` mirrors, height values render with the locale's numeral system and the unit label leads correctly, and the tide curve on Spot Detail does **not** mirror (time on the x-axis remains left-to-right, which is a chart convention, with the axis labelled accordingly). | | |
| UI Spec | [Window row] / `WindowRow` / tap → Spot Detail / `AppMotion.listItemAppear` (stagger 0.03s, cap 6) / `impact(.light)` on tap — [Skeleton] / `TideSkeletonView` / flat baseline resolving into curve / `AppMotion.skeletonShimmer` / none — [Day gap] / 24pt spacer + `.footnote` date / static / none / none |
| Figma | None — spec-driven |
| Dependencies | NOAA CO-OPS availability → Section 24.2; bundled station index → Section 24.2 |

#### Feature [E02-F02] — Rule-Based Scoring & Ranked Verdict

| Field | Content | Priority | Effort |
|---|---|---|---|
| User Story | As a Window Chaser, I want every window scored against my own rules and shown as one ranked list across all my spots, so that the decision is a glance instead of a comparison. | 🔴 P0 | XL |
| Context | The core loop and the North Star surface. Merges derivation output (E02-F01) with MET Norway samples, applies R-2.2.1 through R-2.3.1, and renders the Windows tab. Includes the post-window outcome prompt that feeds KR1.1. |
| Domain Rule Ref | R-2.2.1 → `ScoringUseCase.score(window:rule:samples:clock:)`, a pure function with an injected clock / R-2.2.2, R-2.2.3, R-2.3.1 → `WindowsViewModel.rankedWindows` / `AppError.forecastUnavailable` and `AppError.forecastRejected(reason:)` on failure |
| API Contract | First: `GET https://api.weather.gov/points/{4dp},{4dp}`, then `GET https://api.weather.gov/gridpoints/{office}/{x},{y}`, reading `windSpeed`, `windGust`, `windDirection` and `skyCover`. On failure: `GET https://api.met.no/weatherapi/locationforecast/2.0/complete?lat={4dp}&lon={4dp}` — auth required: NO, but a unique identifying `User-Agent` containing contact information is MANDATORY (403 without) and coordinates MUST carry at most 4 decimals (403 with 5+). Response cached per `Expires`; revalidated with `If-Modified-Since`. Licence CC BY 4.0, attribution mandatory (R-4.2.1). |
| Acceptance Criteria | **AC1** [UT-F202-01] P0 Edge: EMPTY_STATE — *Given* 3 active spots and zero windows clearing 30 minutes in the 7-day horizon, *When* the Windows tab renders, *Then* `EmptyStateView` shows headline "Nothing in range", body "No window in the next 7 days clears your rules for these spots.", CTA "Loosen a rule" → `.ruleEditor(spotId:)` for the spot with the highest near-miss score, and no spinner is shown at any point. **AC2** [UT-F202-02] P0 Edge: OFFLINE — *Given* cached extremes but `ForecastSample` rows past their `expiresAt` and no connectivity, *When* scoring runs, *Then* every window scores under R-2.2.3 with `confidence == .tideOnly`, `score ≤ 50`, verdict capped at `.marginal`, each row shows the `colorWarning` partial badge, and the rationale begins "Tide only — no wind data". **AC3** [UT-F202-03] P0 Edge: BOUNDARY — *Given* a rule with `gustComfortKnots = 12` and `gustCutoffKnots = 20` and a window whose max gust is exactly 20.0 kt, *When* scoring runs, *Then* `speedFactor == 0.0`, `windFactor == 0.0` and `verdict == .skip` by the hard cutoff in R-2.2.2 regardless of a perfect tide factor; *And Given* max gust 19.9 kt, *Then* `speedFactor > 0` and the verdict follows the score band; *And Given* a score of exactly 70, *Then* `verdict == .go` (≥ is inclusive); *And Given* exactly 40, *Then* `.marginal`. **AC4** [UT-F202-04] P0 Edge: CONCURRENT — *Given* pull-to-refresh is in flight, *When* the user pulls again within 500 ms, *Then* the second gesture is ignored (`.refreshable` is already active), exactly one `TaskGroup` runs, no MET Norway request is duplicated for the same spot, and the 10-minute manual-bypass limiter in R-2.5.1 is decremented once, not twice. **AC5** [UT-F202-05] P0 Edge: PERMISSION — *Given* notification permission has never been requested, *When* the Windows list renders GO verdicts, *Then* no permission prompt appears, no notification is scheduled, and the "Arm Window" affordance is fully available — the permission request happens only inside the arm flow (R-3.2.1, E03-F01 AC5). **AC6** [UT-F202-06] P0 Edge: ERROR_RECOVERY — *Given* MET Norway returns HTTP 403, *When* the response is handled, *Then* `AppError.forecastRejected(reason:)` fires, all affected windows re-score under R-2.2.3, a diagnostic logs the outbound `User-Agent` string and the coordinate decimal count (because 403 from this service indicates our own non-compliance), the user sees "Wind data is unavailable right now. Showing tide-only scores." with Retry, and the retry is deferred at least 30 minutes [+ `AppMotion.errorShake` on the banner, `notification(.error)` haptic]. **AC7** [UT-F202-07] P0 Edge: ANIMATION — *Given* `accessibilityReduceMotion == true` and a refresh that changes the ranking, *When* rows re-sort, *Then* rows move to their new positions instantly with an opacity crossfade at `AppDuration.fast` instead of `AppMotion.verdictReveal`, score bars set to their final width with no fill animation, and no `AppMotion.windowBandFill` runs anywhere. **AC8** [UT-F202-08] P0 Edge: MEMORY_PRESSURE — *Given* the ranked list holds 400 scored windows across 9 spots and a memory warning fires, *When* it is handled, *Then* `ForecastSample` rows for windows outside the visible 7-day span are released from memory, the `LazyVStack` retains only on-screen rows plus one screen of buffer, scroll position is preserved exactly, and peak memory returns below 150 MB on iPhone 12. **AC9** [UT-F202-09] P0 Edge: UNSAVED_CHANGES — *Given* the post-window outcome prompt is open with an assessment selected but not submitted, *When* the user swipes the sheet down, *Then* the sheet dismisses without writing a `WindowOutcome` (this is a low-stakes optional prompt — a confirmation dialog here would be user-hostile), and the prompt does not reappear for that window. **AC10** [UT-F202-10] P0 Edge: INTERRUPTED_FLOW — *Given* the user is mid-scroll through the ranked list, *When* the app is backgrounded for 4 hours and returns, *Then* scroll position is restored via `@SceneStorage`, a refresh is triggered because the forecast cache has passed `expiresAt`, rows update in place without jumping the scroll offset, and any row whose verdict changed is marked with a one-time `AppMotion.verdictReveal`. **AC11** [UT-F202-11] P0 Edge: DEEP_LINK — *Given* the app is backgrounded, *When* `tidewindow://window/{uuid}` is opened from a widget, *Then* the app foregrounds directly to `.spotDetail(spotId:focusWindow:)` with that window's band highlighted and scrolled into view, and if the window has already expired the app opens Spot Detail scrolled to the next window with a `.footnote` "That window has passed". **AC12** [UT-F202-12] P0 Edge: RTL_LAYOUT — *Given* the device locale is `ar`, *When* a scored row renders, *Then* the score bar fills from right to left, the verdict label and spot name lead from the right, the factor breakdown sheet mirrors its columns, wind bearing is described textually in the localized compass vocabulary rather than by an unmirrored arrow glyph, and all monospaced numerals remain left-to-right within their own runs per Unicode bidi rules. | | |
| UI Spec | [Score bar] / `ScoreBar` / width = score/100, `colorAccent` fill for `.go`, `colorTextSecondary` for `.marginal`, 30% opacity for `.skip` / `AppMotion.verdictReveal` / none — [Verdict label] / `Text` / `.headline` Semibold for `.go`, `.subheadline` Regular `colorTextSecondary` for others / none / none — [Partial badge] / `PartialBadge` / `colorWarning` outline, `.caption` / `AppMotion.verdictReveal` / none — [Pull to refresh] / `.refreshable` / threshold 80pt, checkmark draw on success, never a spinner / `AppDuration.fast` crossfade / `notification(.success)` — [Outcome prompt] / `.sheet(.medium)` / 3 options + Skip / `AppSpring.modal` / `impact(.light)` |
| Figma | None — spec-driven |
| Dependencies | E02-F01 (derivation) │ MET Norway availability → Section 24.2 │ MET Norway TOS compliance (User-Agent, 4-dp coordinates, caching) → Section 24.3 |

#### Feature [E02-F03] — Window Detail & Tide Curve

| Field | Content | Priority | Effort |
|---|---|---|---|
| User Story | As a Coastal Surveyor, I want to see the curve, the bracketing extremes, the datum and the station, so that I can trust the number and cite it. | 🟡 P1 | L |
| Context | The signature-moment screen. `Canvas` + `TimelineView` tide curve with the accent Window Band; linked scrubber updating tide height, wind, gust and cloud together (borrowed device from Windy, Section 0.5.2). |
| Domain Rule Ref | R-1.2.1 (interpolated vs continuous curve) │ R-1.2.2 (datum display) │ R-2.5.2 (staleness marking) |
| API Contract | Harmonic stations only: `...&product=predictions&interval=6&datum=MLLW&units=metric` for a ±12 h span. Subordinate stations: no additional call; curve interpolated from `hilo` extremes. |
| Acceptance Criteria | AC1 [UT-F203-01] P1 — the Window Band renders as a `colorAccent` fill under the curve between `startAt` and `endAt`, filling left-to-right via `AppMotion.windowBandFill` driven by `TimelineView(.periodic(from:by: 1))` while `now` is inside the window. AC2 [UT-F203-02] P1 — scrubbing updates the tide height, wind speed, gust, and cloud readouts as one linked group, with `impact(.light)` at each whole-hour crossing. Until the user scrubs, the group describes now, or `startAt` when now is off the chart. AC3 [UT-F203-03] P1 BOUNDARY — scrubbing to the exact `startAt` shows the interpolated height matching `midHeightMeters` computation to within 0.005 m. AC4 [UT-F203-04] P1 — a subordinate station renders the interpolated curve with a `.footnote` "Interpolated between published extremes" and the raw extremes marked as dots. AC5 [UT-F203-05] P1 — every numeral on screen carries unit + datum + fetch timestamp reachable in the same VoiceOver element (AP-05). AC6 [UT-F203-06] P1 ANIMATION — with `reduceMotion` the band renders at its correct current fill fraction statically and updates once per minute instead of continuously. |
| UI Spec | [Curve] / `TideCurveCanvas` / 1.5pt `colorPrimary` stroke, no gradient fill (AP-03) / `AppMotion.windowBandFill` / none — [Scrubber] / `ScrubHandle` / drag, monospaced readout / none (direct manipulation) / `impact(.light)` hourly — [Arm button] / `PrimaryButtonStyle` / pinned below curve / `AppMotion.buttonPress` / `impact(.light)` |
| Figma | None — spec-driven |
| Dependencies | E02-F01, E02-F02 |

### EPIC [E03] — LIVE WINDOW

| Epic Field | Content |
|---|---|
| Epic Goal | Carry the armed window out of the app and onto the Lock Screen, so the user stops checking. Tied to O1; the North Star numerator is defined by arming plus attendance. |
| Epic KPI | Share of GO verdicts that are armed > 25%; Live Activity start success rate > 98% on devices with Activities enabled |
| Domain Rules | R-3.1.1 Single Armed Window │ R-3.1.2 Duration Cap and Forced End │ R-3.2.1 Notification Scope Restriction │ R-4.1.1 (Pro gate) |

#### Feature [E03-F01] — Live Activity for the Armed Window

| Field | Content | Priority | Effort |
|---|---|---|---|
| User Story | As a Window Chaser, I want the window I committed to running on my Lock Screen, so that I can stop opening the app and just watch the countdown while I drive and rig up. | 🔴 P0 | XL |
| Context | The signature moment leaves the app here. One armed window at a time (R-3.1.1). Lock Screen presentation plus all three Dynamic Island presentations. Updates are local (app-driven + `BGProcessingTask`), no APNs server in V1. |
| Domain Rule Ref | R-3.1.1 → `ArmWindowUseCase.arm(window:)` / `AppError.windowAlreadyArmed(spotName:)`, `AppError.entitlementRequired(feature:)`, `AppError.liveActivityUnavailable(reason:)`. R-3.1.2 → `LiveActivityCoordinator.endIfNeeded()`. R-3.2.1 → `NotificationScheduler.scheduleLeadOnly(for:)` |
| API Contract | None — ActivityKit is a system framework. Content state is computed locally from already-cached `TideWindow` and `ForecastSample` rows; no network call is made by the Activity itself. |
| Acceptance Criteria | **AC1** [UT-F301-01] P0 Edge: EMPTY_STATE — *Given* no window is armed, *When* the Windows tab renders, *Then* no pinned armed row exists, no Activity is running, and the Lock Screen shows nothing from TideWindow; the app never starts a placeholder or "waiting" Activity. **AC2** [UT-F301-02] P0 Edge: OFFLINE — *Given* an armed window and no connectivity, *When* the Activity updates, *Then* the countdown continues correctly from locally cached data, the wind figure carries the `colorWarning` stale marker with its fetch time, and `staleDate` is set to `endAt + 15 min` so the system degrades the presentation rather than showing a wrong value. **AC3** [UT-F301-03] P0 Edge: BOUNDARY — *Given* `armLeadMinutes = 180` and a window lasting 6 hours (total 9 h > the 8 h HIG-01 cap), *When* the user arms it, *Then* `activityStart` is set to `endAt − 8 h` so the Activity lifetime is exactly 8 h, the app shows a `.footnote` "Live Activity starts 5 hours before the window", and the lead notification still fires at the user's chosen 180-minute lead. *And Given* the window ends, *Then* `Activity.end` is called with `.after(endAt + 15 min)` and the Activity is gone by `endAt + 16 min`. **AC4** [UT-F301-04] P0 Edge: CONCURRENT — *Given* window A is `running`, *When* the user taps "Arm Window" on window B, *Then* a `.confirmationDialog` offers "Replace armed window" / "Keep [spot A]", and on confirm A's Activity is ended `.immediate` **before** B's is requested, so at no instant do two Activities exist. **AC5** [UT-F301-05] P0 Edge: PERMISSION — *Given* notification permission is `.notDetermined`, *When* the user taps "Arm Window" for the first time, *Then* a pre-prompt sheet appears first with headline "One alert, only for this window" and body "TideWindow will notify you [N] minutes before the window opens. That's the only notification it ever sends." with "Not now" and "Allow"; only "Allow" triggers the system prompt; a denial still arms the window and still starts the Live Activity, and the app never re-prompts. **AC6** [UT-F301-06] P0 Edge: ERROR_RECOVERY — *Given* `ActivityAuthorizationInfo().areActivitiesEnabled == false`, *When* the user arms, *Then* the window transitions to `armed` anyway, the lead notification schedules, `AppError.liveActivityUnavailable(reason:)` renders as a one-time inline row with "Open Settings", and the app does not treat this as a failed arm [+ no `errorShake` — this is an informational state, not an error the user caused]. **AC7** [UT-F301-07] P0 Edge: ANIMATION — *Given* `accessibilityReduceMotion == true`, *When* the Live Activity and the in-app armed row render, *Then* the Window Band updates in discrete one-minute steps instead of a continuous `AppMotion.windowBandFill`, the in-app arm confirmation uses an opacity change rather than `AppSpring.success`, and no bounce or scale animation occurs anywhere in the arm flow. **AC8** [UT-F301-08] P0 Edge: MEMORY_PRESSURE — *Given* a memory warning while an Activity is running, *When* it is handled, *Then* the Activity's `ContentState` remains valid because it holds only value types already computed (no image, no large payload), the widget extension is unaffected as it is a separate process, and on returning to the app the armed row rebinds to the same window with no re-arm. **AC9** [UT-F301-09] P0 Edge: UNSAVED_CHANGES — *Given* the Rule Editor is open with unsaved changes for the spot that owns the armed window, *When* the user saves, *Then* the armed window is re-derived, and because its identity may no longer exist the app disarms it with `AppError.dataInvalidated(reason:)`, ends the Activity `.immediate`, and surfaces the new top window highlighted but **not** auto-armed; if the user cancels the editor instead, the armed window is untouched. **AC10** [UT-F301-10] P0 Edge: INTERRUPTED_FLOW — *Given* an Activity is running, *When* the app is force-quit by the user, *Then* the Activity continues to render from its last `ContentState` and its `staleDate` governs degradation; on next launch the app reconciles `Activity.activities` against the store, and any Activity whose window no longer exists is ended `.immediate`. **AC11** [UT-F301-11] P0 Edge: DEEP_LINK — *Given* an Activity is on the Lock Screen, *When* the user taps it, *Then* the app opens directly at `.spotDetail(spotId:focusWindow:)` for that window with the band scrolled into view — never at the Windows tab requiring further navigation (HIG-03) — and the Lock Screen and Dynamic Island presentations contain **no element resembling a button** (HIG-03). **AC12** [UT-F301-12] P0 Edge: RTL_LAYOUT — *Given* the device locale is `ar`, *When* the Live Activity renders, *Then* the Lock Screen presentation mirrors its leading/trailing content, the countdown uses `Text(timerInterval:countsDown:)` so the system handles bidi and locale numerals, the Window Band fills right-to-left, and the compact Dynamic Island leading/trailing pair swaps sides. | | |
| UI Spec | [Lock Screen] / `TideWindowActivityView` / spot name `.headline`, countdown `Text(timerInterval:)` monospaced, Window Band 6pt tall, wind + gust `.footnote` / `AppMotion.windowBandFill` / none — [DI compact leading] / `water.waves` symbol `.medium` / static / none — [DI compact trailing] / countdown, monospaced digits / per-second / none — [DI minimal] / `water.waves` / static / none — [DI expanded] / spot name + band + tide height + gust / `AppMotion.windowBandFill` / none — [Arm button in-app] / `PrimaryButtonStyle` / disabled while arming / `AppMotion.buttonPress` / `impact(.medium)` on successful arm |
| Figma | None — spec-driven |
| Dependencies | E02-F02 (a scored window must exist) │ E04-F02 (entitlement) │ ActivityKit availability on device → Section 24.2 |

#### Feature [E03-F02] — Home & Lock Screen Widget

| Field | Content | Priority | Effort |
|---|---|---|---|
| User Story | As a Window Chaser, I want the next window on my Home Screen without opening anything, so the check costs zero taps. | 🟡 P1 | M |
| Context | `TimelineProvider` populated entirely from cached predictions — no network at render time, which is possible only because tide predictions are computed far ahead. |
| Domain Rule Ref | R-2.3.1 (ordering determines which window the widget shows) │ R-2.5.2 (staleness marking carries into the widget) |
| API Contract | None — reads the shared SwiftData store via an App Group. |
| Acceptance Criteria | AC1 [UT-F302-01] P1 — timeline entries every 30 minutes out to 48 hours, generated with zero network calls. AC2 [UT-F302-02] P1 EMPTY_STATE — no spots → widget shows "Add a spot" with a deep link to `.addSpot`. AC3 [UT-F302-03] P1 — `systemSmall` shows the single top-ranked window; `systemMedium` shows the top three. AC4 [UT-F302-04] P1 — tapping any row deep-links to `tidewindow://window/{uuid}`. AC5 [UT-F302-05] P1 — a `.tideOnly` window renders the partial marker in the widget too, never a bare score. AC6 [UT-F302-06] P1 RTL — the widget mirrors under `ar`. |
| UI Spec | [Widget row] / `WidgetWindowRow` / static / none (widgets do not animate) / none |
| Figma | None — spec-driven |
| Dependencies | App Group container shared with the main app → Section 24.2 |

#### Feature [E03-F03] — Armed Window Lead Notification

| Field | Content | Priority | Effort |
|---|---|---|---|
| User Story | As a Window Chaser, I want one alert before the window I armed, so I can leave on time without watching the clock. | 🟠 P2 | S |
| Context | The **only** notification in the app (R-3.2.1, AP-06). Scheduled at arm time, cancelled on disarm. |
| Domain Rule Ref | R-3.2.1 → `NotificationScheduler.scheduleLeadOnly(for:)` / `AppError.liveActivityUnavailable(reason:)` is unrelated — a notification failure never blocks arming |
| API Contract | None — local `UNTimeIntervalNotificationTrigger`. |
| Acceptance Criteria | AC1 [UT-F303-01] P2 — exactly one pending request exists at any time; a unit test asserts `getPendingNotificationRequests().count <= 1`. AC2 [UT-F303-02] P2 — disarming cancels the request within the same transaction. AC3 [UT-F303-03] P2 — title "[Spot name] opens in [N] min", body "Score [S] · [tide stage], gust [G] kt [direction]" — final copy, no placeholders. AC4 [UT-F303-04] P2 — tapping routes to `.spotDetail(spotId:focusWindow:)`. AC5 [UT-F303-05] P2 — the notification contains no marketing, upsell, or re-engagement copy of any kind (AP-06). |
| UI Spec | N/A — system notification presentation |
| Figma | None — spec-driven |
| Dependencies | E03-F01 |

### EPIC [E04] — RULES & SUBSCRIPTION

| Epic Field | Content |
|---|---|
| Epic Goal | Let the user encode their own local knowledge, and make that encoding — not a capped counter — the thing they pay for. Tied to O3; drives KR3.1 and KR3.2. |
| Epic KPI | Share of paying users who have edited ≥1 custom rule > 75%; trial → paid > 8% |
| Domain Rules | R-4.1.1 Spot Cap │ R-4.1.2 Horizon │ R-4.1.3 Downgrade Preserves Data |

#### Feature [E04-F01] — Custom Rule Editor

| Field | Content | Priority | Effort |
|---|---|---|---|
| User Story | As a Window Chaser, I want to write down the rule I already carry in my head for each spot, so the app stops guessing and starts checking. | 🟡 P1 (Pro) | L |
| Context | Opens with Stage + Gust only; progressive disclosure per Section 5.4 reveals height band, then direction arc, then cloud/light — in scoring-weight order. Live preview re-scores the next 20 windows as the user drags. |
| Domain Rule Ref | R-2.2.1 (the editor's fields are exactly the formula's inputs) │ R-4.1.1 (`isCustom` requires `.pro`) |
| API Contract | None — local computation against cached data. |
| Acceptance Criteria | AC1 [UT-F401-01] P1 — every threshold change re-scores the next 20 windows within 100 ms on iPhone 12 and updates the preview score bars via `AppMotion.verdictReveal`. AC2 [UT-F401-02] P1 VALIDATION — `gustCutoffKnots <= gustComfortKnots` → `AppError.validationFailed` with copy "Enter a gust cutoff above the comfort limit.", field focused, `AppMotion.errorShake` [+ `notification(.error)`]. AC3 [UT-F401-03] P1 UNSAVED_CHANGES — dismissing with a dirty draft → `.confirmationDialog` "Discard rule changes?" / destructive "Discard" / "Keep Editing". AC4 [UT-F401-04] P1 PERMISSION/ENTITLEMENT — a `.free` user opening the editor sees the preset read-only with a Pro lock and a single CTA to the paywall; no field is editable and no partial edit is possible. AC5 [UT-F401-05] P1 — the direction control is a draggable compass arc showing a live count "[N] of the next 20 windows pass", never a numeric bearing text field (Section 5.6 bridge). AC6 [UT-F401-06] P1 RTL — the compass dial does not mirror (bearings are geographic) but every label and the arc-width stepper do. |
| UI Spec | [Compass arc] / `BearingArcControl` / drag centre + pinch width / `AppSpring.card` / `impact(.light)` at each 5° detent — [Threshold stepper] / `ThresholdStepper` / ±1 unit, monospaced value / `AppDuration.instant` / `impact(.light)` — [Preview bars] / `ScoreBar` / live / `AppMotion.verdictReveal` / none |
| Figma | None — spec-driven |
| Dependencies | E02-F02 (scoring engine) │ E04-F02 (entitlement) |

#### Feature [E04-F02] — Subscription & Entitlement

| Field | Content | Priority | Effort |
|---|---|---|---|
| User Story | As a user who relies on this weekly, I want to pay for the version that holds all my spots and my own rules, without losing anything if I stop. | 🟡 P1 | M |
| Context | StoreKit 2, one subscription group, monthly $4.99 / annual $39.99, 7-day free trial. Entitlement cached in Keychain and re-verified at most daily. |
| Domain Rule Ref | R-4.1.1, R-4.1.2, R-4.1.3 → `EntitlementService.current()` / `AppError.entitlementRequired(feature:)`, `AppError.purchaseFailed(underlying:)` |
| API Contract | StoreKit 2 (`Product.products(for:)`, `Transaction.currentEntitlements`). No receipt-validation server in V1 — on-device verification only. |
| Acceptance Criteria | AC1 [UT-F402-01] P1 — the paywall always names the feature that triggered it at the top ("Custom rules are part of TideWindow Pro."). AC2 [UT-F402-02] P1 OFFLINE — StoreKit unreachable → the last cached entitlement is honoured; if none was ever cached, `.free`; the paywall shows "Can't reach the App Store" with Retry rather than a blank product list. AC3 [UT-F402-03] P1 — "Restore Purchases" is present on the paywall and in Settings. AC4 [UT-F402-04] P1 DOWNGRADE — on expiry, R-4.1.3 archives all but the 3 most recent spots and no user data is deleted; a unit test asserts row counts before and after are equal. AC5 [UT-F402-05] P1 — subscription terms, price, period, and a link to the privacy policy and terms are visible on the paywall without scrolling, per App Store Guideline 3.1.2. AC6 [UT-F402-06] P1 CONCURRENT — double-tapping "Start free trial" issues exactly one purchase request; the button is disabled from the first tap. |
| UI Spec | [Plan toggle] / `SegmentedPlanPicker` / monthly/annual / `AppSpring.button` / `impact(.light)` — [CTA] / `PrimaryButtonStyle` / `colorAccent` fill, the only accent element on screen / `AppMotion.buttonPress` / `impact(.medium)` on success — [Feature table] / `ComparisonTable` / scroll-revealed / `AppMotion.listItemAppear` / none |
| Figma | None — spec-driven |
| Dependencies | App Store Connect subscription configuration → Section 24.2 |

## Section 12 — SCREENS & NAVIGATION

> Gate G-09: Every screen MUST have an AppRoute enum case. NO string-based NavigationLink anywhere in the codebase.

### 12.1 AppRoute Enum

```swift
enum AppRoute: Hashable {
  case windows                                            // Tab 1 root
  case spotDetail(spotId: UUID, focusWindow: UUID?)       // from list, widget, Live Activity
  case factorBreakdown(windowId: UUID)                    // sheet
  case provenance(stationId: String)                      // sheet — station, datum, fetch times
  case spots                                              // Tab 2 root
  case addSpot(prefill: SpotPrefill?)                     // sheet, 3 steps
  case stationPicker(spotId: UUID)                        // push within addSpot or from detail
  case accessPoints(spotId: UUID)                         // push from spotDetail
  case ruleEditor(spotId: UUID)                           // sheet
  case outcomePrompt(windowId: UUID)                      // sheet, medium detent
  case settings                                           // Tab 3 root
  case dataSources                                        // push from settings — attribution, R-4.2.1
  case paywall(context: PaywallContext)                   // sheet, large detent
  case onboarding(step: OnboardingStep)                    // fullScreenCover, first launch only
}

struct SpotPrefill: Hashable { let latitude: Double; let longitude: Double; let name: String? }
enum PaywallContext: Hashable { case spotCap, customRule, horizon, liveActivity, settings }
enum OnboardingStep: Int, Hashable { case placeSpot = 1, confirmStation = 2, choosePreset = 3 }
```

### 12.2 Screen Inventory

| Screen | AppRoute | ViewModel | Entry Points | P0 ACs |
|---|---|---|---|---|
| Windows | `.windows` | `WindowsViewModel` | App launch, Tab 1, Tab 1 re-tap | E02-F02 AC1–AC12 |
| Spot Detail | `.spotDetail(spotId:focusWindow:)` | `SpotDetailViewModel` | Window row tap, widget deep link, Live Activity tap, notification tap | E02-F01 AC11, E03-F01 AC11 |
| Factor Breakdown | `.factorBreakdown(windowId:)` | `FactorBreakdownViewModel` | Tap any score | E02-F02 AC3 |
| Provenance | `.provenance(stationId:)` | `ProvenanceViewModel` | Tap the station chip on any screen | E02-F03 AC5 |
| Spots | `.spots` | `SpotsViewModel` | Tab 2, Tab 2 re-tap | E01-F01 AC1 |
| Add Spot | `.addSpot(prefill:)` | `AddSpotViewModel` | "+" on Spots, onboarding step 1, deep link | E01-F01 AC1–AC12 |
| Station Picker | `.stationPicker(spotId:)` | `StationPickerViewModel` | Add Spot step 2, "Change station" on Spot Detail | E01-F01 AC3, AC6 |
| Access Points | `.accessPoints(spotId:)` | `AccessPointsViewModel` | Spot Detail section header tap | E01-F02 AC1–AC5 |
| Rule Editor | `.ruleEditor(spotId:)` | `RuleEditorViewModel` | Spot Detail, "Loosen a rule" empty-state CTA | E04-F01 AC1–AC6 |
| Outcome Prompt | `.outcomePrompt(windowId:)` | `OutcomeViewModel` | Automatic, on first foreground after a `completed` window | E02-F02 AC9 |
| Settings | `.settings` | `SettingsViewModel` | Tab 3 | — |
| Data Sources | `.dataSources` | `DataSourcesViewModel` | Settings row | R-4.2.1 |
| Paywall | `.paywall(context:)` | `PaywallViewModel` | Any Pro-gated action, Settings | E04-F02 AC1–AC6 |
| Onboarding | `.onboarding(step:)` | `OnboardingViewModel` | First launch only | E01-F01 AC11 |

### 12.3 Navigation Flow

| # | Flow | Presentation | Back Label | Notes |
|---|---|---|---|---|
| 1 | Launch → Onboarding (first launch only) | `.fullScreenCover` | N/A | Cannot swipe to dismiss; the only exit is completing step 3 or "Skip for now" on step 1, which lands on an empty Windows tab |
| 2 | Windows → Spot Detail | push | "Windows" | Standard `NavigationStack` push |
| 3 | Spot Detail → Access Points | push | "[Spot name]" | Truncated to 12 chars in the back button |
| 4 | Spot Detail → Station Picker | push | "[Spot name]" | Re-binding a station voids that spot's windows (R-2.1.1 re-run) |
| 5 | Any → Factor Breakdown | `.sheet([.medium])` | N/A | Dismiss: swipe-down or "Done". Not dirty-guarded — read-only |
| 6 | Any → Provenance | `.sheet([.medium])` | N/A | Read-only; contains the outbound link to the NOAA station page |
| 7 | Spots → Add Spot | `.sheet([.large])` | N/A | Dirty guard active (E01-F01 AC9) |
| 8 | Spot Detail → Rule Editor | `.sheet([.large])` | N/A | Dirty guard active (E04-F01 AC3) |
| 9 | Any Pro-gated action → Paywall | `.sheet([.large])` | N/A | `interactiveDismissDisabled(false)` — the paywall must always be escapable |
| 10 | Foreground after a completed window → Outcome Prompt | `.sheet([.medium])` | N/A | No dirty guard by design (E02-F02 AC9); shown at most once per window |
| 11 | Live Activity / widget / notification tap → Spot Detail | Root reset to `.windows`, then push `.spotDetail` | "Windows" | Deep link must land on content, not a tab root (HIG-03) |
| 12 | Settings → Data Sources | push | "Settings" | Contains all three attributions and their licence links |

## Section 13 — REUSABLE COMPONENT CATALOG

> Gate G-08: Every UI pattern used ≥2 times MUST be in this section.

### 13.1 UI Components

| Component | Protocol / Type | States | Accessibility / Notes |
|---|---|---|---|
| `PrimaryButtonStyle` | `ButtonStyle` | `isLoading: Bool`, `isDisabled: Bool` | label = action verb + subject ("Arm Window", "Add a Spot"); hint = nil; trait = `.button`. `colorAccent` fill — the only accent element permitted per screen (0.5.3) |
| `SecondaryButtonStyle` | `ButtonStyle` | `isDisabled: Bool` | Same label pattern; `colorSurface` fill + `colorBorder` hairline, never a shadow (AP-02) |
| `ScoreBar` | `View` | `score: Int`, `verdict: Verdict`, `confidence: WindowConfidence` | `isAccessibilityElement = false` — the bar is combined into the parent row's element so VoiceOver reads "Score 82 of 100, go" once, not twice. Fill: `colorAccent` for `.go`, `colorTextSecondary` for `.marginal`, 30% opacity for `.skip` (AP-01) |
| `VerdictLabel` | `View` | `verdict: Verdict` | Weight-and-position encoding, never colour alone (AP-01, G-12). `.headline` Semibold for `.go`; `.subheadline` Regular `colorTextSecondary` otherwise. Symbol: `checkmark.circle` / `minus.circle` / `xmark.circle`, all `.medium` |
| `WindowRow` | `View` | `isArmed: Bool`, `isPressed: Bool` | `.accessibilityElement(children: .combine)`; label = "[Spot], [verdict], score [N] of 100, [start]–[end], [rationale]"; hint = "Double-tap to open"; trait = `.button` |
| `TideCurveCanvas` | `View` | `scrubOffset: CGFloat?`, `bandFillFraction: Double` | `.accessibilityChartDescriptor` exposes the curve to the VoiceOver Audio Graph rotor. The chart is also adjustable: one swipe up or down moves the scrub by 30 minutes and speaks the readouts; the raw curve is not a static image |
| `TideSkeletonView` | `View` | `phase: CGFloat` (0→1) | `isAccessibilityElement = false` (decorative). Flat baseline stroke that resolves into the curve — never a spinner (H-07) |
| `PartialBadge` | `View` | `confidence: WindowConfidence` | label = "Tide only, no wind data" / "Data from [time]"; trait = `.staticText`; `colorWarning` outline, `.caption` |
| `StationChip` | `View` | `isStale: Bool` | label = "Station [name], [id], [distance]"; hint = "Double-tap for datum and source"; trait = `.button` |
| `MeasurementText` | `View` | `value: Double`, `unit: Unit`, `datum: String?`, `predictedFor: Date?` | **Enforces AP-05.** Renders value with `.monospacedDigit()`, unit in `.footnote` `colorTextSecondary`, and combines value + unit + datum + timestamp into one accessibility element. No other component may render a bare numeral |
| `EmptyStateView` | `View` | `appeared: Bool` | label = headline; hint = CTA description; trait = `.staticText`. Symbol always explicitly named — never "an appropriate icon" |
| `ErrorStateView` | `View` | `error: AppError` | label = error description; hint = "Double-tap to retry"; trait = `.button` |
| `OfflineBanner` | `View` | `isVisible: Bool` | `colorWarning`; VoiceOver announces once on appear via `.accessibilityAddTraits(.updatesFrequently)` and an `AccessibilityNotification.Announcement` |
| `StepDots` | `View` | `current: Int`, `total: Int` | `.accessibilityValue("Step [current] of [total]")`, trait `.updatesFrequently` |
| `ThresholdStepper` | `View` | `value: Double`, `range: ClosedRange<Double>` | `.accessibilityValue` MANDATORY: "[value] [unit]"; `.accessibilityAdjustableAction` wired to increment/decrement |
| `BearingArcControl` | `View` | `centre: Double`, `arcWidth: Double` | `.accessibilityValue("Centre [N] degrees, arc [W] degrees"); two `.accessibilityAdjustableAction`s selected by a custom rotor, because a single adjustable cannot express two dimensions |
| `ConfirmationDialogModifier` | `ViewModifier` | `isPresented: Bool` | Destructive button always last; Cancel always present; alert trait |
| `ToastView` | `View` | `isVisible: Bool`, `message: String`, `style: .success/.warning/.error` | Auto-dismiss 4 s; VoiceOver announce on appear. `colorSuccess` permitted here — this is system feedback, not a verdict (0.5.3) |
| `SurfaceTierModifier` | `ViewModifier` | `tier: SurfaceTier` (.base/.raised/.floating) | Enforces AP-02 in code: `.raised` applies fill + hairline and **cannot** apply a shadow; `.floating` applies material + shadow and **cannot** apply a border. The modifier is the only sanctioned way to style a surface |

### 13.2 Service / Repository Protocols

| Protocol | Key Methods | Impl Class | Mock Class / Injected via |
|---|---|---|---|
| `SpotRepository` | `fetchAll()` / `fetch(id:)` / `save(_:)` / `delete(id:)` / `archive(id:)` → `Result<T, AppError>` | `SwiftDataSpotRepository` | `MockSpotRepository` / `AppDependencies.spotRepository` |
| `TidePredictionRepository` | `extremes(stationId:from:to:)` / `continuous(stationId:around:)` / `refresh(stationId:horizon:)` → `Result<[TideExtreme], AppError>` | `CoOpsTidePredictionRepository` | `MockTidePredictionRepository` / `AppDependencies.tideRepository` |
| `ForecastRepository` | `samples(latitude:longitude:covering:)` / `invalidate(spotId:)` → `Result<[ForecastSample], AppError>` | `MetNoForecastRepository` (owns the compliant `User-Agent` and the 4-dp truncation — R-1.1.2) | `MockForecastRepository` / `AppDependencies.forecastRepository` |
| `AccessPointRepository` | `points(near:radiusMeters:)` → `Result<[AccessPoint], AppError>` | `OverpassAccessPointRepository` | `MockAccessPointRepository` / `AppDependencies.accessPointRepository` |
| `StationIndex` | `nearest(to:limit:)` / `station(id:)` / `refreshIndex()` → `Result<[Station], AppError>` | `BundledStationIndex` | `MockStationIndex` / `AppDependencies.stationIndex` |
| `WindowDerivationUseCase` | `derive(extremes:rule:horizon:clock:)` → `[TideWindow]` — pure, no throws, no I/O | `WindowDerivationUseCaseImpl` | not mocked — tested directly / `AppDependencies.derivation` |
| `ScoringUseCase` | `score(window:rule:samples:clock:)` → `ScoredResult` — pure, no throws, no I/O | `ScoringUseCaseImpl` | not mocked — tested directly / `AppDependencies.scoring` |
| `LiveActivityService` | `arm(window:leadMinutes:)` / `disarm()` / `reconcile()` → `Result<Void, AppError>` | `ActivityKitLiveActivityService` | `MockLiveActivityService` / `AppDependencies.liveActivity` |
| `NotificationScheduler` | `scheduleLeadOnly(for:leadMinutes:)` / `cancelAll()` / `pendingCount()` | `UNNotificationScheduler` | `MockNotificationScheduler` / `AppDependencies.notifications` |
| `EntitlementService` | `current()` / `purchase(_:)` / `restore()` / `observeTransactions()` → `Result<Entitlement, AppError>` | `StoreKitEntitlementService` | `MockEntitlementService` / `AppDependencies.entitlement` |
| `AnalyticsService` | `track(_ event: AnalyticsEvent)` | `LocalAnalyticsService` | `MockAnalyticsService` / `AppDependencies.analytics` |
| `Clock` | `now: Date` | `SystemClock` | `FixedClock(at:)` / `AppDependencies.clock` — mandatory injection so every scoring test is deterministic |

## Section 14 — MOTION LANGUAGE & EMOTION CONTRACT

> Gate G-03: Every AppMotion token referenced in Features (Section 11) MUST have a definition here FIRST.

### 14.1 Spring Tokens — AppSpring

> Values below are FILLED from Section 0.5.5 (motion personality: **snappy & confident**), not copied from the reference baseline.

| Token | Value (.spring(...)) | Reference baseline (gentle & fluid) | Use Case |
|---|---|---|---|
| `AppSpring.navigation` | response: 0.32 / dampingFraction: 0.82 / blendDuration: 0 | 0.4 / 0.86 / 0 | NavigationStack push/pop, screen-level transitions |
| `AppSpring.card` | response: 0.28 / dampingFraction: 0.78 / blendDuration: 0 | 0.35 / 0.80 / 0 | Card expand/collapse, context-menu preview, compass arc |
| `AppSpring.button` | response: 0.24 / dampingFraction: 0.72 / blendDuration: 0 | 0.3 / 0.6 / 0 | Button press scale effect |
| `AppSpring.list` | response: 0.34 / dampingFraction: 0.80 / blendDuration: 0 | 0.45 / 0.85 / 0 | List item appear stagger, ranked re-sort |
| `AppSpring.modal` | response: 0.42 / dampingFraction: 0.84 / blendDuration: 0 | 0.5 / 0.88 / 0 | Sheet present/dismiss |
| `AppSpring.success` | response: 0.30 / dampingFraction: 0.85 / blendDuration: 0 | 0.4 / 0.5 / 0 | Save / arm confirmation — settles with **no visible overshoot** |
| **Derivation note** | Snappy & confident (0.5.5) compresses response by ~20% and pulls damping into 0.72–0.84 so every acknowledgement settles without overshoot. `AppSpring.success` deliberately breaks *upward* to 0.85 — far above the 0.5 baseline — because a visible celebratory bounce contradicts the clinical-precise register and AP-04: arming a window records a preference, it does not achieve anything. | — | — |

### 14.2 Duration Tokens — AppDuration

| Token | Value | Use Case |
|---|---|---|
| `AppDuration.instant` | 0.10s | Haptic visual echo, stepper increment, toggle state |
| `AppDuration.fast` | 0.18s ★ (baseline 0.20s) | Icon swap, colour change, refresh-timestamp crossfade, reduceMotion fallbacks |
| `AppDuration.standard` | 0.26s ★ (baseline 0.30s) | Most transitions; the ranked-list re-sort — at 0.30s the re-sort reads as a shuffle rather than an instrument update (0.5.5) |
| `AppDuration.deliberate` | 0.40s ★ (baseline 0.45s) | Onboarding step reveals only |
| `AppDuration.skeleton` | 1.6s looped | `TideSkeletonView` shimmer cycle — never used for content transitions |

### 14.3 Named Presets — AppMotion

| Preset Name | Spring + Duration | Scope / Use | Haptic Pair |
|---|---|---|---|
| `AppMotion.screenEnter` | `AppSpring.navigation` / `AppDuration.standard` | NavigationStack push destination | none |
| `AppMotion.screenExit` | `AppSpring.navigation` / `AppDuration.standard` | NavigationStack pop source | none |
| `AppMotion.listItemAppear` | `AppSpring.list` + stagger 0.03s (baseline 0.04s) | `LazyVStack` window rows, station rows, access-point rows; max 6 staggered (H-05) | none |
| `AppMotion.buttonPress` | `AppSpring.button` `scaleEffect(0.98)` (baseline 0.96) | All tappable elements. 0.98 not 0.96: an instrument acknowledges, it does not deform (0.5.5) | `impact(.light)` |
| `AppMotion.successBounce` | `AppSpring.success` `scaleEffect(1.04 → 1.0)` | Spot saved, rule saved, window armed. **1.04, not 1.2** — perceptible confirmation with no overshoot (AP-04) | `notification(.success)` |
| `AppMotion.verdictReveal` | `AppSpring.list`, width interpolation on `ScoreBar` | A score bar's width changing: rank re-sort, live rule-editor preview | none |
| `AppMotion.windowBandFill` | **Linear**, 1.0s per tick, driven by `TimelineView(.periodic(from:by: 1))`, non-interruptible | **The signature moment.** The accent band's left-to-right fill on `TideCurveCanvas` and in the Live Activity. Deliberately NOT a spring: it represents real elapsed time, and a spring here would misrepresent the clock (0.5.5) | none |
| `AppMotion.skeletonShimmer` | `AppDuration.skeleton` linear loop | ALL loading states (never a spinner for content — H-07) | none |
| `AppMotion.errorShake` | Custom keyframe ±8pt / 0.40s | Validation error on submit; network error banner | `notification(.error)` |

> ★ `AppMotion.confettiBurst` is **deleted** from this catalogue and must not be reintroduced. Rationale: AP-04 — everything this app produces is a forecast, and celebrating an unverified prediction is a trust violation. The clinical-precise register (0.5.1) has no celebratory vocabulary at all.

### 14.4 Motion Hierarchy Rules

| # | Rule | Enforcement |
|---|---|---|
| H-01 | Single Source of Truth | `AppMotion.swift` is generated from PRD Section 14. Do NOT edit the file manually. Do NOT define animations inline in Views. |
| H-02 | No Direct Animation API | FORBIDDEN: `.animation(.easeIn)`, `Animation.linear`, bare `withAnimation { }`. USE ONLY `.animation(AppMotion.xxx, value: state)`. Sole exception: `AppMotion.windowBandFill`, which is defined here as linear and is accessed through the token, not constructed at the call site. |
| H-03 | Max 3 Elements Animated | Maximum 3 elements animated simultaneously per screen. On Windows, a re-sort animates position + score-bar width + verdict label opacity = exactly 3. |
| H-04 | Reduce Motion Required | `@Environment(\.accessibilityReduceMotion)` MUST be present in every View using a spring or keyframe. Fallback = opacity transition at `AppDuration.fast`. |
| H-05 | Stagger Max 6 | List stagger cap 6 items; items 7+ appear instantly. |
| H-06 | Haptic-Motion Sync | Haptic must match the visual moment, not precede or follow it. Pairs are defined in 14.3 and nowhere else. |
| H-07 | No Spinner for Content | `ProgressView` spinner FORBIDDEN for content loading; `TideSkeletonView` is mandatory. Spinner permitted only inside the form-submit button state in Section 16.4. |

### 14.5 Screen Animation Contracts

| Screen → Destination | Enter Preset | Exit Preset + Empty State |
|---|---|---|
| Windows → Spot Detail | `AppMotion.screenEnter` | `AppMotion.screenExit` / Empty: `EmptyStateView` fades in at `AppDuration.standard`, no stagger |
| Windows → Outcome Prompt (sheet) | System sheet, `AppSpring.modal` | Swipe-down or "Skip"; no dirty guard (E02-F02 AC9) |
| Windows refresh (in place) | `AppMotion.verdictReveal` on changed rows only; unchanged rows do not animate | Empty: `TideSkeletonView` → `EmptyStateView` crossfade at `AppDuration.fast` |
| Spot Detail → Access Points | `AppMotion.screenEnter` | `AppMotion.screenExit` / Empty: inline `EmptyStateView`, no stagger |
| Spot Detail → Rule Editor (sheet) | System sheet, `AppSpring.modal` | Dirty guard → `.confirmationDialog` |
| Spot Detail → Factor Breakdown (sheet) | System sheet, `AppSpring.modal` | Swipe-down or "Done" |
| Spot Detail → Provenance (sheet) | System sheet, `AppSpring.modal` | Swipe-down or "Done" |
| Spots → Add Spot (sheet) | System sheet, `AppSpring.modal` | Dirty guard → `.confirmationDialog` |
| Add Spot step 1 → step 2 → step 3 | `AppMotion.screenEnter` (horizontal push within the sheet) | `AppMotion.screenExit`; back preserves all prior step state |
| Add Spot → Station Picker | `AppMotion.screenEnter` | `AppMotion.screenExit` / Empty: `ErrorStateView` for `noStationInRange` |
| Any → Paywall (sheet) | System sheet, `AppSpring.modal` | Always dismissible |
| Launch → Onboarding | `.fullScreenCover`, `AppDuration.deliberate` reveal per step | Completing step 3 → Windows with `AppMotion.listItemAppear` on the first scored window |
| Spot Detail → Live Activity (leaves the app) | `AppMotion.successBounce` on the Arm button, then the Activity appears under system control | Disarm → `AppMotion.screenExit` on the armed row, Activity ends `.immediate` |

### 14.6 Empty State Contracts

| Screen | Illustration | Headline (final copy) | CTA |
|---|---|---|---|
| Windows — no spots saved | `mappin.and.ellipse`, 44pt, `colorTextSecondary` | "No spots yet" | "Add a Spot" → `.addSpot(prefill: nil)` |
| Windows — spots saved, nothing clears the rules | `water.waves`, 44pt | "Nothing in range" | "Loosen a rule" → `.ruleEditor(spotId:)` for the highest near-miss spot |
| Windows — offline with no cache at all | `wifi.slash`, 44pt | "No saved predictions yet" | "Try again" → refresh |
| Spots — none saved | `mappin.and.ellipse`, 44pt | "No spots yet" | "Add a Spot" → `.addSpot(prefill: nil)` |
| Spot Detail — station returned no predictions | `chart.xyaxis.line`, 44pt | "No predictions for this station" | "Pick another station" → `.stationPicker(spotId:)` |
| Access Points — nothing tagged nearby | `parkingsign`, 44pt | "No mapped access points" | "View on OpenStreetMap" → external link |
| Station Picker — nothing within 40 km | `mappin.slash`, 44pt | "No NOAA station within 40 km" | "Move the pin" → back to step 1 |
| Rule Editor preview — no passing windows | `line.diagonal`, 32pt inline | "None of the next 20 windows pass" | inline hint only, no CTA — the user is already in the editor |
| Settings → Data Sources | none | — | not an empty-able screen |

### 14.7 Emotion Moments

> Emotion Moments require special motion because of emotional impact. Note that in this app the target emotion is never celebration (AP-04) — it is confirmation and reassurance.

| Moment / Trigger | Target Emotion | Motion Sequence | Fallback (reduceMotion) |
|---|---|---|---|
| First scored window appears (FVM, end of onboarding) | accomplished, oriented | `TideSkeletonView` resolves into the real curve at `AppDuration.standard`, then the top row's `ScoreBar` fills via `AppMotion.verdictReveal` | Skeleton replaced instantly by content; score bar at final width, no fill |
| Window armed | committed, in-control | `AppMotion.successBounce` (1.04→1.0) on the Arm button + `notification(.success)`, then the armed row pins to position 1 via `AppMotion.verdictReveal` | Button label crossfades to "Armed" at `AppDuration.fast`; row moves instantly |
| Window band crosses `now` | present, in-flow | `AppMotion.windowBandFill` — continuous linear fill, in-app and on the Lock Screen simultaneously | Band renders at its correct current fraction, updating in discrete one-minute steps |
| Rule change flips a window from SKIP to GO in the live preview | recognised — "the app understood what I meant" | `AppMotion.verdictReveal` on that bar plus a `VerdictLabel` weight change; no haptic, because the user is mid-drag and a haptic here would read as a detent | Bar and label snap to final state |
| Post-window outcome recorded | heard, not audited | Sheet dismisses at `AppSpring.modal`; a `ToastView` in `colorSuccess` reads "Noted — [Spot] rules updated" only if a rule adjustment was suggested and accepted | Sheet dismisses; toast appears without motion |

## Section 15 — UX & DESIGN REQUIREMENTS

### 15.1 Design Principles (7 immutable principles)

| # | Principle | Definition & Enforcement |
|---|---|---|
| DP-1 | Clarity First | The user does not need to read to understand. On Windows, the top row is identifiable as "the answer" by bar length, weight and position alone. If a label is needed to explain a state → redesign. |
| DP-2 | Emotional Precision | Every interaction has a defined target emotion (Section 5.3, 14.7). "Nice" and "clean" are not valid targets. In this app the vocabulary is confirmation, not celebration (AP-04). |
| DP-3 | Trust through Consistency | Identical patterns behave identically. `MeasurementText` is the ONLY way a numeral reaches the screen, so unit + datum + timestamp are structurally guaranteed (AP-05). |
| DP-4 | Progressive Disclosure | Every screen with >3 decisions has a plan in Section 5.4. The Rule Editor's disclosure order is fixed to the scoring-weight order, so the user tunes the highest-impact factor first. |
| DP-5 | Forgiveness by Default | Destructive actions confirm. Downgrade archives, never deletes (R-4.1.3). Disarming is always one tap and never confirms — reversing a commitment must be cheaper than making it. |
| DP-6 | Performance as UX | Skeleton instead of spinner. The 6 s fan-out deadline (R-2.4.1) exists so the list is never held hostage by one slow service. Visible frame drop on the tide curve = P0 bug. |
| DP-7 | Accessible by Default | VoiceOver, Dynamic Type and Reduce Motion designed before code. The tide curve ships an `AccessibilityChartDescriptor`, not an image label. |

### 15.2 HIG Compliance Checklist

| HIG Area | Requirement | Status | Gate |
|---|---|---|---|
| Navigation | `NavigationStack` with type-safe `AppRoute`. No `NavigationView`. Back button label declared per screen (12.3). | 🔄 | G-09 |
| Tab Bar | 3 tabs (Windows, Spots, Settings). SF Symbol weight `.medium` throughout. Re-tap at root scrolls to top; re-tap at depth pops to root. **No badges anywhere in V1** (0.5.6 row 5). | 🔄 | G-10 |
| Typography | Named TextStyles `.largeTitle` → `.caption2` only. No hardcoded font sizes. Test at xSmall and AX5. `.monospacedDigit()` on all live and columnar numerals (AP-07). | 🔄 | G-12 |
| Color | Semantic Color Sets, Light/Dark pairs. No hardcoded hex in code. Contrast ≥ 4.5:1 AA. Single accent hue app-wide (0.5.3). | 🔄 | G-12 |
| Spacing | 4pt base grid; scale 4/8/12/16/24/32. `.safeAreaInset` respected. Home indicator clearance ≥ 34pt. | 🔄 | G-10 |
| Touch Targets | Minimum 44×44pt for every interactive element, including the scrub handle and the compass arc control. | 🔄 | G-12 |
| Gestures | Swipe-back never overridden — the tide-curve scrub gesture uses `.highPriorityGesture` bounded to the chart's frame with a 12pt inset from the screen edge so the system edge-swipe wins (Section 16.1). | 🔄 | G-10 |
| Dark Mode | Elevated-dark tiers per HIG-02: base `colorBackground`, raised `colorSurface`, floating = system material. Every screen spec'd for both appearances. | 🔄 | G-11 |
| Live Activities | Bounded event ≤ 8 h, ended immediately at window end (HIG-01). No element resembling a button in Lock Screen or Dynamic Island presentations; tap opens the app at the relevant content (HIG-03). All three Dynamic Island presentations supported. | 🔄 | G-11 |
| Widgets | `TimelineProvider` with no network at render. No animation in widget presentations. | 🔄 | G-11 |
| Loading States | `TideSkeletonView` instead of spinner for content. `ProgressView` permitted only inside a submit button. No empty white screen at any point. | 🔄 | G-08 |
| Notifications | Permission requested only at first arm, after value, behind a pre-prompt. Exactly one notification category exists (R-3.2.1). | 🔄 | G-11 |

> Status: ✅ Done │ 🔄 In Progress │ ❌ Blocked │ N/A Not Applicable

### 15.3 Design System

| Asset / Token | Source / Specification |
|---|---|
| Figma Design System | None. This project is spec-driven: Section 0.5 + Section 15 are the design system of record, and the build framework generates `AppTheme.swift`, `AppColors.swift` and `AppFonts.swift` from them. |
| Color Tokens | Section 0.3 → `Assets.xcassets/Colors/` — semantic naming: `colorPrimary`, `colorBackground`, `colorTextPrimary`, … Each token is one Color Set with an "Any, Dark" appearance pair. |
| Typography Scale | SF Pro Display (headings) + SF Pro Text (body and numerals). Named Dynamic Type TextStyles only; fixed pt values FORBIDDEN. |
| Icon Library | SF Symbols only — no custom icon set (0.5.4). Vocabulary: `water.waves`, `arrow.up.right`, `arrow.down.right`, `wind`, `cloud.fill`, `mappin.and.ellipse`, `mappin.slash`, `parkingsign`, `ferry`, `figure.walk`, `bolt.horizontal`, `bolt.horizontal.fill`, `chart.xyaxis.line`, `checkmark.circle`, `minus.circle`, `xmark.circle`, `wifi.slash`, `line.diagonal`. |
| Spacing Tokens | 4 / 8 / 12 / 16 / 24 / 32pt — `enum Spacing` in `DesignSystem.swift`. |
| Component Library | Maps 1:1 with the Section 13.1 catalogue. |
| **Heading weight + tracking** (Phase 2M) | SF Pro Display · **Semibold** · tracking **tight** (`.tracking(-0.4)` at `.largeTitle`, `-0.2` at `.title2`, 0 below `.headline`) — from Section 0.5.4 |
| **Body weight** (Phase 2M) | SF Pro Text · **Regular** — from Section 0.5.4 |
| **SF Symbols weight — ONE value app-wide** (Phase 2M) | **`.medium`**. Mixing weights across screens is a G-14 failure. The only sanctioned variation is `.fill` vs outline for active-vs-inactive state, at the same `.medium` weight. |
| **Numeric rendering** (Phase 2M) | `.monospacedDigit()` MANDATORY on every value that updates live or sits in a column: countdowns, scrub readouts, scores, heights, wind and gust speeds, cloud percentages (AP-07). SF Pro Rounded is FORBIDDEN. |
| **Dark Mode strategy** (Phase 2M) | **Elevated-dark surface tiers** — from Section 0.5.3, anchored to HIG-02 |
| **Depth & elevation tiers** (Phase 2M) | `SurfaceTier.base` (`colorBackground`, flat) │ `.raised` (`colorSurface` + 1pt `colorBorder` hairline, radius 12pt, **no shadow**) │ `.floating` (`.ultraThinMaterial` + shadow radius 16, y 4, opacity 0.25, **no border**). Enforced by `SurfaceTierModifier` (13.1) — from Section 0.5.6 row 1 and AP-02 |
| **Density decision** | **compact** → `rowHeight` **64pt**, `sectionGap` **24pt**. The build framework generates `AppTheme.swift` from these two numbers. |

## Section 16 — INTERACTION CHOREOGRAPHY

> Gate G-10: Every list, form, sheet and gesture has a spec here. Missing spec = implementation cannot start.

### 16.1 Gesture Vocabulary

| Gesture | Scope | Behavior & Conflicts |
|---|---|---|
| Tap | All tappable elements | `AppMotion.buttonPress` + `impact(.light)`. Debounce 300 ms prevents double-fire (E01-F01 AC4). |
| Long-press | Spot rows (Spots tab), Window rows (Windows tab) | 0.4 s threshold. Context menu preview shows the next three windows as three `ScoreBar`s (0.5.6 micro-interaction e), `AppSpring.card`. Not used for primary discovery. |
| Horizontal drag | `TideCurveCanvas` scrubber | Activation threshold 8pt. Live readout updates during the drag (not on release). `impact(.light)` at each whole-hour crossing. **Conflict resolution:** the chart's gesture area is inset 12pt from the leading screen edge and uses `.highPriorityGesture` only inside that inset region, so the system interactive-pop swipe always wins at the edge. |
| Pinch | `BearingArcControl` | Adjusts arc width 10°–180°. Detent every 5° with `impact(.light)`. Does not conflict with scroll — the control disables the enclosing `ScrollView` while active via `.scrollDisabled(isAdjusting)`. |
| Swipe (horizontal) | Spot rows, Window rows | See 16.2. System swipe-back never overridden. Spring snap threshold 50% of row width. |
| Pull-to-refresh | Windows list, Spot Detail | Threshold 80pt. Success: checkmark draws + timestamp row crossfades at `AppDuration.fast` + `notification(.success)`. **No spinner at any point** (H-07). Subject to the 10-minute manual-bypass limiter (R-2.5.1). |
| Tab re-tap | All three tabs | At root: scroll to top. At depth: pop to root. See 17.2. |

### 16.2 List Swipe Actions

| List | Leading Action | Trailing Action(s) |
|---|---|---|
| Windows list (window rows) | SF: `bolt.horizontal` / colour: `colorAccent` / label: "Arm" / haptic: `impact(.medium)` / full-swipe: enabled. Shown only for `.go` and `.marginal` windows; `.skip` rows have no leading action | SF: `chart.xyaxis.line` / colour: `colorSecondary` / label: "Details" / full-swipe: disabled. **No destructive action** — a window is derived data and cannot be deleted |
| Spots list | SF: `pencil` / colour: `colorSecondary` / label: "Edit rule" / haptic: `impact(.light)` / full-swipe: enabled | Destructive: SF `archivebox` / colour: `colorWarning` / label: "Archive" / confirm: **not** required (archiving is reversible, R-4.1.3) / undo: a `ToastView` with "Undo" for 4 s. True delete lives only inside Spot Detail behind a `.confirmationDialog` |
| Access Points list | None — explicit | None — explicit. This list is read-only reference data |
| Station Picker list | None — explicit | None — explicit. Selection is by tap |

### 16.3 Keyboard & Form Handling

| Rule | Specification |
|---|---|
| Avoid | Keyboard overlapping content is FORBIDDEN. `.scrollDismissesKeyboard(.interactively)` plus `ScrollView` bottom padding equal to the keyboard inset on every form. |
| Focus | **Add Spot step 1** — spot name field: `.focused` on appear, `.submitLabel(.next)` → search field, `.textInputAutocapitalization(.words)`, `.autocorrectionDisabled(false)`. **Search field**: `.submitLabel(.search)`, `.keyboardType(.default)`, `.autocorrectionDisabled(true)` (place names). **Rule Editor name field**: `.focused` NOT on appear (the thresholds are the point, not the name), `.submitLabel(.done)`. **Threshold fields**: `.keyboardType(.decimalPad)`, `.submitLabel(.done)` — decimal pad has no return key, so the toolbar "Done" is the only dismissal and is therefore mandatory here. |
| Toolbar | Every form has `.toolbar { ToolbarItemGroup(placement: .keyboard) }` with "Done" trailing. On the Rule Editor, additionally "Previous"/"Next" chevrons because it has more than two fields. Always shown, never conditionally hidden. |
| Validation | Real-time with a 300 ms debounce for threshold fields; `onBlur` for the name field. `colorWarning` border + `exclamationmark.triangle` symbol + error text below the field. Summary only after a failed submit. |
| Submit | Submit button shows an inline `ProgressView` replacing its label (the one sanctioned spinner, H-07), fields become read-only, disabled during submit, re-enabled on error with the form contents preserved. |

### 16.4 Form Submission Flow

| State | UI / Behavior |
|---|---|
| Idle | Submit enabled only when every required field is valid. Pending validation = disabled, not enabled-then-rejected. |
| Loading | Label → `ProgressView`. Fields read-only. Double-submit prevented by `.disabled(isSubmitting)` set synchronously on the first tap (E01-F01 AC4, E04-F02 AC6). Back navigation blocked. |
| Success | `AppMotion.successBounce` + `notification(.success)` → dismiss or advance within 800 ms. |
| Error | `AppMotion.errorShake` + `notification(.error)` → inline error below the offending field, focus moved to it, submit re-enabled. **The form is never cleared.** |

### 16.5 Sheet / Modal Presentation

| Type | Condition | Dismiss / Behavior |
|---|---|---|
| `.sheet([.large])` | Add Spot, Rule Editor, Paywall | Add Spot and Rule Editor: `.interactiveDismissDisabled(isDirty)` + `.confirmationDialog` on attempted dismiss. Paywall: `.interactiveDismissDisabled(false)` always — a paywall that traps the user is a review rejection and a trust failure. |
| `.sheet([.medium])` | Factor Breakdown, Provenance, Outcome Prompt, Arm pre-prompt | Freely dismissible; read-only or optional content. Outcome Prompt deliberately has no dirty guard (E02-F02 AC9). |
| `.fullScreenCover` | Onboarding | Cannot swipe to dismiss. Exit only via completing step 3 or "Skip for now" on step 1. |
| `.alert` | None in V1 | Deliberately unused. Every error in Section 9.4 has an inline recovery surface; an alert would interrupt a decision the user is mid-way through making. |
| `.confirmationDialog` | Discard spot / discard rule changes / replace armed window / delete spot | Destructive button uses `.destructive` role and is listed first per iOS convention with Cancel always present and last. Copy is stated verbatim in the relevant AC. |

## Section 17 — NATIVE iOS INTEGRATION

> Gate G-11: Deep links, notifications and Live Activities must be verified on a physical device.

### 17.1 Navigation Bar & Title

| Screen | Navigation Title | Display Mode / Right Items |
|---|---|---|
| Windows | "Windows" | `.inline` — the ranked list owns the first paint (0.5.6 row 5). Right: none. Background hidden at scroll offset 0, materialises to `.thinMaterial` above 8pt |
| Spot Detail | "[Spot name]" | `.inline` │ Right: "Edit" → `.ruleEditor(spotId:)` |
| Factor Breakdown | "Score breakdown" | `.inline` (sheet) │ Right: "Done" |
| Provenance | "[Station name]" | `.inline` (sheet) │ Right: "Done" |
| Spots | "Spots" | `.inline` │ Right: "+" → `.addSpot(prefill: nil)` |
| Add Spot | "New Spot" | `.inline` (sheet) │ Left: "Cancel" │ Right: "Next" / "Save" on step 3 |
| Station Picker | "Choose Station" | `.inline` │ Right: none |
| Access Points | "Access" | `.inline` │ Right: none |
| Rule Editor | "[Rule name]" | `.inline` (sheet) │ Left: "Cancel" │ Right: "Save" |
| Outcome Prompt | none | sheet with no navigation bar │ "Skip" as a `.footnote` text button |
| Settings | "Settings" | `.inline` │ Right: none |
| Data Sources | "Data Sources" | `.inline` │ Right: none |
| Paywall | none | sheet with no navigation bar │ Close "✕" top-trailing, 44×44pt |
| Onboarding | none | fullScreenCover, no bar │ "Skip for now" `.footnote` on step 1 only |

> Every title above is `.inline`. There is no `.large` title in this app: `.large` consumes 52pt of vertical space that on Windows would push the second-ranked window below the fold on an iPhone SE, and the screen's job is comparison.

### 17.2 Tab Bar

| Tab # | Icon (SF Symbol) | Label | Badge / Re-tap Behavior |
|---|---|---|---|
| Tab 1 | `water.waves` / `water.waves` (selected uses `colorAccent` tint at the same `.medium` weight) | "Windows" | Badge: **none, ever** (0.5.6 row 5) / Re-tap at root: scroll to top; at depth: pop to root |
| Tab 2 | `mappin.and.ellipse` / `mappin.circle.fill` | "Spots" | Badge: none / Re-tap at root: scroll to top; at depth: pop to root |
| Tab 3 | `gearshape` / `gearshape.fill` | "Settings" | Badge: none / Re-tap at root: scroll to top; at depth: pop to root |

### 17.3 Deep Links

| URL Pattern | AppRoute Destination | Behavior / Notes |
|---|---|---|
| `tidewindow://windows` | `.windows` | Reset the navigation stack to root |
| `tidewindow://window/{uuid}` | `.spotDetail(spotId:focusWindow:)` | From widget and Live Activity. Resolves the window's owning spot, resets to root, pushes detail, scrolls the band into view. If the window has expired: open the spot scrolled to the next window with a `.footnote` "That window has passed". Invalid UUID → `.windows` |
| `tidewindow://spot/{uuid}` | `.spotDetail(spotId:focusWindow: nil)` | Works on cold launch; derives that spot first so the screen paints with real data (E02-F01 AC11). Unknown UUID → `.spots` |
| `tidewindow://spot/add?lat={d}&lon={d}` | `.addSpot(prefill:)` | Coordinates truncated to 4 dp on ingestion (R-1.1.2). If onboarding is incomplete, the link is queued and executed immediately after onboarding rather than dropped (E01-F01 AC11) |
| `tidewindow://settings/sources` | `.dataSources` | Target of the attribution links |

> No deep link requires authentication — the app has no accounts. Pro-gated destinations open and then present the paywall in context rather than refusing the link.

### 17.4 Push Notifications

| Notification ID | Trigger | Title / Body (final copy) | Tap Action |
|---|---|---|---|
| `WINDOW_LEAD` | Scheduled locally at arm time, fires at `startAt − armLeadMinutes` | Title: "[Spot name] opens in [N] min" / Body: "Score [S] · [stage], gust [G] kt [direction]" | → `.spotDetail(spotId:focusWindow:)` |

> This is the **only** notification the app can construct (R-3.2.1, AP-06). Permission is requested at first arm, behind the pre-prompt specified in E03-F01 AC5, never at launch. Denial fallback: the window still arms and the Live Activity still runs; the app never re-prompts and never nags.

### 17.5 Spotlight Search

| Entity | Indexed Fields / Keywords |
|---|---|
| Spot | `title`: spot.name │ `contentDescription`: "[station name] · [rule name]" │ `keywords`: [spot.name, station.name, station.id, rule.name] │ `thumbnailData`: nil │ Indexed on transition to `active`; de-indexed on archive or delete. **Coordinates are never indexed** — Spotlight items are not covered by the app's own encryption (Section 20.2) |

### 17.6 Quick Actions

| Action | SF Symbol | Deep Link / AppRoute |
|---|---|---|
| "Add a Spot" | `mappin.and.ellipse` | `AppRoute.addSpot(prefill: nil)` |
| "Next Window" | `water.waves` | `AppRoute.spotDetail` for the current top-ranked window, resolved at launch; falls back to `.windows` if none |

### 17.7 Widgets (WidgetKit)

| Field | Spec |
|---|---|
| Widget Sizes | `systemSmall` (top window), `systemMedium` (top three), `accessoryRectangular` (Lock Screen: top window, one line), `accessoryInline` (Lock Screen: "[Spot] [start time]") |
| Timeline Strategy | `.after(date)` — entries every 30 minutes out to 48 hours, regenerated on app foreground and on any arm/disarm. **Zero network at render time**: all entries are computed from cached `TideExtreme` and `ForecastSample` rows in the App Group container |
| Intent Configuration | `AppIntentConfiguration` with one parameter: "Spot" — `nil` means "best across all spots" (default), or the user pins one specific spot |

## Section 18 — ADAPTIVE LAYOUT & PLATFORM CONTRACT

### 18.1 iPad Adaptation

| iPad Scenario | Layout Behavior |
|---|---|
| Regular width (iPad) | `NavigationSplitView` with `.columnVisibility(.doubleColumn)`: sidebar = the ranked Windows list; detail = Spot Detail with the tide curve at full width. The tab bar collapses into sidebar sections. |
| Compact width (iPhone, iPad Slide Over) | `NavigationStack` single column, tab bar visible. Every screen works standalone. |
| Multi-tasking (50/50, 1/3) | Compact fallback. Minimum content width 320pt: below that the tide curve drops its y-axis labels (retaining the accessible chart descriptor) rather than compressing the plot area. |

### 18.2 Safe Area & Home Indicator

| Rule | Enforcement |
|---|---|
| Content insets | `.safeAreaInset(edge: .bottom)` for the pinned "Arm Window" button on Spot Detail. Bottom padding is never hardcoded. |
| Home indicator | ≥ 34pt clearance. `.ignoresSafeArea()` used only by the map on Add Spot step 1, never by a data surface. |
| Keyboard safe area | `.scrollDismissesKeyboard(.interactively)` on every form; the submit button is never covered. |

### 18.3 Dynamic Island

| State | Content |
|---|---|
| Compact leading | `water.waves` symbol, `.medium`, `colorAccent` when the window is currently open, `colorTextSecondary` before it opens |
| Compact trailing | Countdown via `Text(timerInterval:countsDown:)`, `.monospacedDigit()` |
| Minimal | `water.waves` symbol only |
| Expanded | Leading: spot name `.headline`. Trailing: tide height with unit and datum via `MeasurementText`. Bottom: the Window Band at 6pt with `AppMotion.windowBandFill`, plus gust `.footnote`. **No control that resembles a button** (HIG-03) |

### 18.4 Orientation

| Screen | Portrait | Landscape |
|---|---|---|
| Windows | Supported | Supported — the list keeps a max content width of 560pt and centres, rather than stretching rows across an iPad's full width |
| Spot Detail | Supported | Supported — the tide curve gains height priority and the factor breakdown moves alongside it |
| Add Spot (map) | Supported | Supported |
| Onboarding | Supported | Supported |
| Live Activity / widget | System-controlled | System-controlled |

## Section 19 — ACCESSIBILITY SPECIFICATION

> Gate G-12: VoiceOver order table correct per screen. 0 traps. Contrast ≥ 4.5:1. "Disabled" ≠ reduced motion. Audit on a physical device.

### 19.1 VoiceOver Reading Order

| Screen | VoiceOver Order (per element) | Label (exact text) | Trait |
|---|---|---|---|
| Windows | 1. Nav title / 2. Offline or stale banner (if present) / 3. Day header / 4. Window row (combined) / 5. …repeat rows / 6. Refresh hint | 1. "Windows" / 2. "Offline. Showing your last saved windows." / 3. "Thursday 6 August" / 4. "Cove B, go, score 82 of 100, 4:10 PM to 6:40 PM, falling tide, gust 9 knots from northwest" / 6. "Pull down to refresh" | 1. `.header` / 2. `.staticText` + announcement on appear / 3. `.header` / 4. `.button` |
| Spot Detail | 1. Nav title / 2. Station chip / 3. Verdict summary / 4. Tide chart / 5. Scrub readout / 6. Factor breakdown link / 7. Access points section / 8. Arm button / 9. Attribution | 1. "[Spot name]" / 2. "Station Point Bonita, 9414815, 4.1 kilometres" / 3. "Go, score 82 of 100" / 4. "Tide curve, 4:10 PM to 6:40 PM window" / 5. "1.2 metres above M L L W, predicted, at 4:10 PM" / 6. "Score breakdown" / 7. "Access points, 3 items" / 8. "Arm Window" / 9. "Data sources" | 1. `.header` / 2. `.button` / 3. `.staticText` / 4. chart descriptor (Audio Graph rotor) / 5. `.staticText` `.updatesFrequently` / 6. `.button` / 7. `.header` / 8. `.button` / 9. `.button` |
| Add Spot step 1 | 1. Nav title / 2. Cancel / 3. Step indicator / 4. Name field / 5. Search field / 6. Map / 7. Use my location (if permitted) / 8. Next | 1. "New Spot" / 2. "Cancel" / 3. "Step 1 of 3" / 4. "Spot name" / 5. "Search for a place" / 6. "Map. Pin at [latitude], [longitude]" / 7. "Use my location" / 8. "Next" | 1. `.header` / 2. `.button` / 3. `.staticText` / 4–5. text field / 6. `.allowsDirectInteraction` with a "Move pin" custom action / 7–8. `.button` |
| Station Picker | 1. Nav title / 2. Station rows in ascending distance / 3. "Why this matters" footnote | 1. "Choose Station" / 2. "Point Bonita, 9414815, 4.1 kilometres, harmonic station, selected" / 3. "Tide predictions come from this station, not from your pin." | 1. `.header` / 2. `.button` + `.isSelected` / 3. `.staticText` |
| Rule Editor | 1. Cancel / 2. Rule name / 3. Preview summary / 4. Stage control / 5. Gust comfort stepper / 6. Gust cutoff stepper / 7. "More conditions" disclosure / 8. Save | 2. "Rule name" / 3. "12 of the next 20 windows pass" / 4. "Tide stage, falling" / 5. "Comfortable gust limit" / 6. "Gust cutoff" / 7. "More conditions" / 8. "Save" | 4. `.button` / 5–6. `.adjustable` with mandatory `accessibilityValue` "[N] knots" / 7. `.button` + `.isExpanded` / 8. `.button` |
| Paywall | 1. Close / 2. Context headline / 3. Plan picker / 4. Price and terms / 5. Start trial / 6. Restore / 7. Privacy and Terms links | 1. "Close" / 2. "Custom rules are part of TideWindow Pro" / 3. "Billing period, annual" / 4. "39 dollars 99 per year after a 7-day free trial" / 5. "Start 7-day free trial" / 6. "Restore Purchases" | 1,5,6. `.button` / 3. `.adjustable` / 4. `.staticText` |
| Live Activity (Lock Screen) | 1. Combined element | "TideWindow. Cove B opens in 42 minutes. Score 82 of 100. Gust 9 knots from northwest." | `.staticText` `.updatesFrequently` — no button traits, matching HIG-03 |
| Settings | 1. Nav title / 2. Units / 3. Arm lead time / 4. Horizon / 5. Subscription / 6. Data Sources / 7. Analytics opt-in | 2. "Units, imperial" / 3. "Alert lead time, 60 minutes" / 4. "Planning horizon, 7 days" / 7. "Share anonymous usage data, off" | 2–4. `.button` / 7. `.switch` with `accessibilityValue` |

> **Focus-trap audit:** no screen in this app disables `.accessibilityHidden` on a container while presenting a modal; every sheet is dismissible by the VoiceOver escape gesture, including the paywall. The onboarding `fullScreenCover` is the only non-swipe-dismissible surface and exposes "Skip for now" on step 1 as its escape.

### 19.2 Dynamic Type

| Rule | Specification |
|---|---|
| Text styles | SwiftUI TextStyles only, `.largeTitle` → `.caption2`. No hardcoded sizes. Every screen tested at xSmall and AX5. |
| Layout reflow | At `.accessibilityMedium` and above: `WindowRow` reflows from a single 64pt row to a two-line stacked layout with the `ScoreBar` moving below the spot name; the Windows day headers stop being sticky; the Rule Editor's side-by-side steppers stack vertically; the tide curve keeps its height and drops axis labels rather than shrinking type. |
| Min size | `minimumScaleFactor(0.75)` permitted ONLY on the tab bar labels and the nav title, where truncation is worse than scaling. Never on a numeral. |
| lineLimit | `lineLimit(nil)` for rationale strings and all body content. `lineLimit(1)` only on tab bar labels and nav titles. |
| Fixed heights | FORBIDDEN on any container holding text. `rowHeight: 64pt` from Section 15.3 is a **minimum**, expressed as `.frame(minHeight: 64)`, never `.frame(height: 64)`. |

### 19.3 Color Contrast Ratios

| Element | Normal Contrast | Disabled Contrast | Verification Tool |
|---|---|---|---|
| Body text on background | ≥ 4.5:1 (WCAG AA) — measured 16.9:1 Light / 16.2:1 Dark | 3.0:1 minimum via `.opacity(0.38)` + `.allowsHitTesting(false)` | Xcode Accessibility Inspector |
| Secondary text (units, datum, timestamps) | ≥ 4.5:1 — measured 5.1:1 Light / 8.4:1 Dark | N/A | Xcode Accessibility Inspector |
| Headline / large text (≥ 18pt) | ≥ 3.0:1 | N/A | Contrast Analyser |
| `ScoreBar` accent fill against `colorSurface` | ≥ 3.0:1 (non-text UI component) | 30% opacity for `.skip` rows — permitted because the verdict is ALSO carried by weight, position and symbol (AP-01), so opacity is never the sole channel | Xcode Accessibility Inspector |
| Primary button label on its fill (`colorOnAccent`, `colorOnPrimary`) | ≥ 3.0:1 (headline) — measured 4.25:1 / 7.43:1 Light, 9.59:1 / 8.95:1 Dark | N/A | `scripts/contrast-check.sh` |
| `colorWarning` partial badge outline on `colorSurface` | ≥ 3.0:1 | N/A | Manual review |
| Error state text | ≥ 4.5:1 | N/A | Xcode Accessibility Inspector |
| Tide curve stroke on `colorBackground` | ≥ 3.0:1 | N/A | Manual review — the curve is meaningful, not decorative |

> **No state in this app is conveyed by colour alone.** Verdict = bar length + weight + position + symbol. Staleness = badge text + timestamp, not a tint. Selected tab = `.fill` symbol variant + tint. Armed = `bolt.horizontal.fill` symbol + pinned position + label.

### 19.4 Reduce Motion

| Rule | Enforcement |
|---|---|
| Global env | `@Environment(\.accessibilityReduceMotion)` injected into every View using a spring or keyframe. Never checked inline inside a subview. |
| Fallback | Every preset has a named alternative: `screenEnter`/`screenExit` → opacity crossfade at `AppDuration.fast`. `listItemAppear` → all rows appear simultaneously at t=0. `buttonPress` → opacity 1.0→0.85→1.0. `successBounce` → label crossfade, no scale. `verdictReveal` → bar set to final width instantly. `windowBandFill` → band renders at its correct current fraction, updating in discrete one-minute steps rather than continuously. `skeletonShimmer` → static `colorSkeleton` fill, no loop. `errorShake` → `colorWarning` border appears at `AppDuration.fast` with no translation. |
| ❌ FORBIDDEN | "Disabled" is NOT a reduceMotion fallback. Every animation above has a *named alternative that still communicates the state change*. Disabled means non-interactive: `.opacity(0.38)` + `.allowsHitTesting(false)`, never a transparency trick to fake it. |
| Also honoured | `@Environment(\.accessibilityDimFlashingLights)` — the Window Band's fill never pulses or flashes under any setting; it only advances. |

### 19.5 Voice Control Labels

| Rule | Spec |
|---|---|
| Unique action labels | Every actionable element on a screen has a unique `.accessibilityLabel`. On Windows, rows are labelled by spot name, so two spots may never share a name — enforced by validation in `AddSpotViewModel.save()` with copy "You already have a spot called [name]." |
| Visible label match | The visible text and the `accessibilityLabel` match for every button: "Arm Window", "Add a Spot", "Pick another station", "Loosen a rule". Where a button is icon-only (the map pin control, the close ✕), the label is the action verb, not the symbol name. |
| Image buttons | `StationChip`, `PartialBadge` and the scrub handle all carry full labels. The SF Symbol name is never used as a label. |

## Section 20 — NON-FUNCTIONAL REQUIREMENTS

> Gate G-01: every NFR has a number + device model + measurement tool. Gate G-06: every PII field and network call has an entry in 20.2 + 20.3.

### 20.1 Performance

| Metric | Target | Measurement Tool |
|---|---|---|
| Cold launch to first paint of the ranked list (from cache) | < 400 ms on iPhone 12 (iOS 17.0) | Instruments Time Profiler — pre-main + post-main |
| Hot launch (background → foreground) | < 200 ms on iPhone 12 | Instruments Timeline |
| Ranked list scroll frame rate, 400 windows | ≥ 60 fps sustained on iPhone 12; ≥ 120 fps on iPhone 15 Pro (ProMotion) | Instruments Core Animation |
| Tide curve render + scrub, 288 six-minute points | ≥ 60 fps sustained during drag on iPhone 12 | Instruments Core Animation, Canvas draw time < 8 ms/frame |
| Scoring 9 spots × 40 windows (pure computation, no I/O) | < 120 ms on iPhone 12 | Swift Testing benchmark + Instruments Time Profiler |
| Rule Editor live preview recompute (20 windows) | < 100 ms on iPhone 12 per threshold change | Instruments Time Profiler |
| Refresh fan-out wall clock (9 spots, warm cache) | < 2.0 s typical; **hard deadline 6.0 s** (R-2.4.1) on normal 4G | Instruments + `signpost` around the TaskGroup |
| CO-OPS request P95 | < 1200 ms on normal 4G | `URLSession` metrics + Charles Proxy |
| MET Norway request P95 | < 900 ms on normal 4G | `URLSession` metrics + Charles Proxy |
| Overpass request P95 | < 4000 ms (public instances are slow and this is off the critical path) | `URLSession` metrics |
| Memory ceiling, 9 spots × 10-year horizon | < 150 MB on iPhone 12 during peak use | Instruments Allocations |
| Widget timeline generation (96 entries) | < 300 ms, well inside the WidgetKit budget | Instruments on the widget extension target |
| Live Activity content update | < 16 ms per update on iPhone 15 Pro | Instruments on the widget extension target |
| Crash rate | < 0.1% of sessions (7-day rolling) | Xcode Organizer (MetricKit) |
| Battery drain, Live Activity running 2 h in background | < 3% on iPhone 12 | Instruments Energy Log |
| On-device store size, 9 spots, 30-day retention | < 25 MB | `URL.resourceValues` on the store file + Instruments |

### 20.2 Security & Privacy Contract

> ⚠️ Gate G-06: every field classified PII / Credential / Financial has an entry here. Compliance target: OWASP MASVS L1. **This app has no user account, no server, and no API keys** — all three data services are key-free — so the security surface is precise location and entitlement state.

| Field / Data | Classification | Storage Method | Logging Policy / Clear on Logout |
|---|---|---|---|
| `Spot.latitude` / `Spot.longitude` | **Sensitive (precise location, user-designated)** | SwiftData `.allowsCloudEncryption`, private CloudKit database | **NEVER LOG.** Not indexed in Spotlight. Not included in analytics events at any precision. No logout exists; deleted with the spot |
| `Spot.forecastLatitude` / `forecastLongitude` | Sensitive (location, 4 dp ≈ 11 m) | SwiftData `.allowsCloudEncryption` | `OSLog .private` only, and only inside the forecast repository's diagnostic path |
| `Spot.name` | PII-adjacent (a user-chosen place name can be identifying in combination) | SwiftData, not encrypted | `OSLog .private`. **NEVER LOG together with coordinates** |
| `AccessPoint.latitude` / `longitude` | Sensitive (co-located with a private spot) | SwiftData `.allowsCloudEncryption` | NEVER LOG |
| `KeychainKey.cachedEntitlement` | Credential-adjacent (entitlement state) | Keychain, `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` | NEVER LOG the value; log only "entitlement resolved" |
| `KeychainKey.experimentAssignments` | Pseudonymous | Keychain, same accessibility class — must survive reinstall or the experiment is invalid | Safe to log the variant name, never the install identifier alongside it |
| `KeychainKey.installIdentifier` | Pseudonymous identifier | Keychain, rotates on explicit user request in Settings | NEVER LOG together with any coordinate or spot name |
| Station ID, station name, station coordinates | Public (published NOAA data) | SwiftData, not encrypted | Safe to log |
| Tide extremes, forecast samples | Public (published scientific data) | SwiftData, not encrypted | Safe to log |
| `WindowOutcome` | Behavioural, user-authored | SwiftData, private CloudKit | Aggregate only in analytics (`attended`, `assessment`); never joined to a spot identifier in an outbound event |
| Payment details | Financial PII | **NEVER STORED** — handled entirely by StoreKit 2 / App Store | NEVER LOG. No receipt server exists in V1 |

> Classification: Credential | PII | Financial PII | Sensitive (health/location) | Public
>
> **Additional controls:** `AppLogger` accepts coordinates only as `OSLogPrivacy.private` — the API makes the unsafe call impossible to write. Analytics events carry no coordinate at any precision and no spot name; spots are referenced by a per-install pseudonymous index (0, 1, 2…), not by UUID. Settings exposes "Delete all data", which removes the SwiftData store, the CloudKit private zone, all Keychain items and the Spotlight index in one action.

### 20.3 Network Security

| Endpoint / Base URL | Auth | Cert Pinning | Timeout / Cache Policy |
|---|---|---|---|
| `https://api.tidesandcurrents.noaa.gov/api/prod/datagetter` | None (key-free public API). `application=TideWindow_iOS` sent on every request, as CO-OPS expects for client identification in its logs | No pinning — a US Government public data endpoint with no credential to protect; pinning would create an availability risk with no confidentiality gain | connect: 6 s / request: 4 s (per R-2.4.1) / cache: `.useProtocolCachePolicy`; predictions additionally cached in SwiftData for 7 days. **Minimum 250 ms spacing between successive CO-OPS calls** (CO-OPS explicitly asks clients to space out load and may throttle) |
| `https://api.tidesandcurrents.noaa.gov/mdapi/prod/webapi/stations.json` | None | No pinning | connect: 6 s / request: 10 s / cache: 30 days. Called at most monthly to refresh the bundled index |
| `https://api.weather.gov` | None (key-free), but an identifying `User-Agent` is required | No pinning | request: 2.5 s / cache: 1 h for the forecast, `max-age` for the point lookup |
| `https://api.met.no/weatherapi/locationforecast/2.0/complete` | None (key-free), **but a unique identifying `User-Agent` containing contact information is MANDATORY** — a missing or generic User-Agent returns HTTP 403, and fake or random identification strings are a TOS breach that can result in a permanent ban | No pinning | connect: 6 s / request: 4 s / cache: **honour the `Expires` header exactly**; revalidate with `If-Modified-Since` from the prior `Last-Modified`; default 1800 s when `Expires` is absent (R-2.5.1). Coordinates truncated to **max 4 decimals** — 5+ decimals returns 403 (R-1.1.2) |
| `https://overpass-api.de/api/interpreter` | None | No pinning | connect: 6 s / request: 20 s / cache: 90 days in SwiftData. Public instances apply per-IP slot-based load shedding with a broad fair-use guideline of roughly 10,000 requests and 1 GB per day per client; our per-user volume is ~1 request per new spot plus a 90-day refresh, so we sit far below it. On a runtime rate-limit error, back off 60 s and degrade to the cached set (ERR-OSM-001) |
| StoreKit 2 | Apple-managed | N/A | System-managed |
| CloudKit (private database) | Apple ID, system-managed | N/A | System-managed |

> TLS 1.2+ enforced by App Transport Security. `NSAllowsArbitraryLoads = false` with **no exceptions**. All four third-party hosts are HTTPS-only.
>
> **The `User-Agent` string is a compliance artifact, not a cosmetic header.** It is constructed once in `MetNoForecastRepository` as `TideWindow/{version} ({support contact URL})` and is covered by a unit test asserting it is non-empty, contains a contact token, and is not a system default. This test is a release blocker.

### 20.4 Privacy Manifest (PrivacyInfo.xcprivacy)

| API Category | APIs Used / Purpose |
|---|---|
| `NSPrivacyAccessedAPITypes` | `NSPrivacyAccessedAPICategoryUserDefaults` — reason `CA92.1` (access only to app's own defaults) │ `NSPrivacyAccessedAPICategoryFileTimestamp` — reason `C617.1` (display file timestamps to the user: cache fetch times shown in the UI) │ `NSPrivacyAccessedAPICategorySystemBootTime` — reason `35F9.1` (measure elapsed time for the refresh deadline). **No DiskSpace API is used** |
| `NSPrivacyCollectedDataTypes` | `NSPrivacyCollectedDataTypeProductInteraction` — linked to user: **NO**, used for tracking: **NO**, purposes: `Analytics`, `AppFunctionality`. Collected only when `UserSettings.analyticsOptIn == true` (opt-in, default off) │ `NSPrivacyCollectedDataTypeCrashData` — via MetricKit / Xcode Organizer, linked: NO, tracking: NO, purpose: `AppFunctionality`. **`NSPrivacyCollectedDataTypePreciseLocation` is NOT declared** because spot coordinates never leave the device except into the user's own private CloudKit database, which is not collection by the developer |
| `NSPrivacyTrackingUsage` | `false` — no tracking, no ATT prompt, no advertising identifier, no third-party SDK. `NSPrivacyTrackingDomains` is therefore empty |
| Third-party SDK manifests | None — V1 ships zero third-party SDKs, which is a deliberate decision to keep this manifest short and truthful (Section 8, Crash Reporting row) |

### 20.5 Scalability & Reliability

| Metric | Target | Implementation Strategy |
|---|---|---|
| Concurrent users | Unbounded — there is no first-party server. The scaling constraint is aggregate load on three third-party services, not our own infrastructure | Per-user request budget enforced client-side: ≤ 30 MET Norway requests/day (R-2.5.1 caching), ≤ 20 CO-OPS requests/day at 250 ms spacing, ≤ 1 Overpass request per new spot. At 10,000 daily active users this is ~300k MET Norway requests/day, which is a scale that warrants proactive contact with MET Norway — logged as RK-10 |
| Data volume per user | < 25 MB with 9 spots and 30-day retention | R-4.2.2 purge on launch; `#Predicate` fetch limits; the ranked list never fetches beyond the horizon |
| Offline capability | **Read-only full function** — every scored window derived from cache remains visible and interactive; arming works offline; only fresh data requires network | SwiftData local cache is the source of truth for rendering; the network layer only refreshes it |
| Third-party SLA | **None available from any of the services.** All are free public services with no uptime guarantee | Each has an explicit degradation path: CO-OPS down → cached extremes, up to 7 days (ERR-TID-001). National Weather Service down → MET Norway, marked as an estimate. Both down → tide-only scoring, verdict capped at MARGINAL (R-2.2.3). Overpass down → access points section only (ERR-OSM-001). No single failure blanks the app |
| Retry strategy | 3 attempts, exponential backoff 2^n seconds, jittered, only for idempotent GETs | Never retries a 403 from MET Norway — a 403 means our request was non-compliant and retrying it identically is both futile and a TOS-relevant behaviour |

### 20.6 Localization & i18n

| Category | Specification |
|---|---|
| Languages V1 | `en-US` only. Pseudo-locale and `ar` RTL testing are performed despite no Arabic translation shipping, because layout mirroring is a P0 AC (RTL_LAYOUT) and must be correct before the first translation lands |
| String Catalog | `String(localized:)` everywhere; no literal strings in Views. `.xcstrings` auto export/import |
| RTL Support | `@Environment(\.layoutDirection)`. Every stack uses leading/trailing, never left/right. Symbols that indicate direction use `.flipsForRightToLeftLayoutDirection`. **Deliberate exceptions, documented so a reviewer does not flag them as bugs:** the map does not mirror (geographic), the tide curve's time axis does not mirror (chart convention, with the axis explicitly labelled), and the compass arc control does not mirror (bearings are geographic) |
| Units & measurement | `Measurement<UnitLength>` and `Measurement<UnitSpeed>` with `.formatted(.measurement(width: .abbreviated))`. Canonical storage is metres and m/s; display follows `UserSettings.unitSystem`, which defaults from `Locale.current.measurementSystem`. Wind is displayed in knots for both systems, because knots is the vernacular of the domain — this is a deliberate departure from the locale default and is stated in Settings |
| Date/Number Format | `.formatted()` with locale-aware `FormatStyle`. Times displayed in the **station's** time zone, not the device's, with the zone abbreviation shown whenever it differs from the device zone. `DateFormatter` is not used directly anywhere |
| String Freeze Date | 2026-09-25 (Phase 6 exit) — after this date no new user-facing string may be added without a translation plan |

## Section 21 — ANALYTICS & INSTRUMENTATION

> Gate G-13: every P0 event fires in the dashboard before passing. **All analytics are opt-in** (`UserSettings.analyticsOptIn`, default false); with the toggle off, no event leaves the device and the local ring buffer is used only for in-app diagnostics.

### 21.1 Event Taxonomy

> ⚠️ Every event uses an `AnalyticsEvent` enum case. Raw string tracking = FORBIDDEN. Names are snake_case and immutable after V1 launch. **No event carries a coordinate, a spot name, or a spot UUID** — spots are referenced by a per-install ordinal index.

| Event Name | Trigger | Properties (key: type — definition) |
|---|---|---|
| `app_opened` | App foreground | `source: String` (direct \| widget \| live_activity \| notification \| deep_link \| spotlight \| quick_action), `session_id: UUID`, `spot_count: Int`, `entitlement: String` |
| `onboarding_step_completed` | Each onboarding step | `step: Int` (1–3), `step_name: String`, `duration_ms: Int` |
| `onboarding_completed` | Step 3 saved | `total_duration_ms: Int`, `used_location: Bool`, `preset_key: String` |
| `spot_created` | A spot reaches `active` | `spot_index: Int`, `station_type: String` (harmonic \| subordinate), `station_distance_m: Int`, `binding_attempts: Int` |
| `spot_binding_failed` | R-1.1.1 finds no station | `nearest_distance_m: Int` |
| `windows_scored` | A scoring pass completes | `window_count: Int`, `spot_count: Int`, `go_count: Int`, `marginal_count: Int`, `skip_count: Int`, `tide_only_count: Int`, `duration_ms: Int`, `deadline_hit: Bool` |
| `window_row_tapped` | A window row is opened | `verdict: String`, `score: Int`, `rank: Int`, `confidence: String` |
| `window_armed` | R-3.1.1 succeeds | `score: Int`, `verdict: String`, `lead_minutes: Int`, `minutes_until_start: Int`, `live_activity_started: Bool` |
| `window_disarmed` | User disarms | `reason: String` (manual \| replaced \| invalidated \| downgrade), `minutes_before_start: Int` |
| `window_attendance_confirmed` | Outcome prompt answered — **the North Star numerator** | `attended: Bool`, `assessment: String?`, `score_at_arm: Int` |
| `rule_edited` | Rule Editor saved | `is_custom: Bool`, `fields_changed: [String]`, `preview_pass_count: Int` |
| `curve_scrubbed` | Scrub gesture ends | `duration_ms: Int`, `hours_traversed: Int` |
| `refresh_triggered` | Pull-to-refresh or auto | `trigger: String` (manual \| foreground \| background), `spots_refreshed: Int`, `duration_ms: Int`, `deadline_hit: Bool`, `cache_bypassed: Bool` |
| `paywall_viewed` | Paywall presented | `context: String` (spot_cap \| custom_rule \| horizon \| live_activity \| settings) |
| `purchase_initiated` | Buy tapped | `product_id: String`, `price_usd: Double`, `currency: String`, `context: String` |
| `purchase_completed` | StoreKit confirms | `product_id: String`, `transaction_id: String`, `price_usd: Double`, `is_trial: Bool` |
| `error_occurred` | Any `AppError` thrown | `error_code: String` (ERR-XXX-000), `screen: String`, `is_retryable: Bool`, `retry_count: Int` |
| `feature_flag_exposure` | A flag is evaluated | `flag_name: String`, `variant: String`, `install_id: UUID` |
| `data_source_degraded` | A service falls back | `service: String` (coops \| metno \| overpass), `mode: String` (cached \| tide_only \| unavailable), `http_status: Int?` |

### 21.2 Conversion Funnels

| Funnel | Steps | Drop-off Alerts |
|---|---|---|
| **Activation (primary)** | `app_opened` → `onboarding_step_completed(1)` → `onboarding_step_completed(2)` → `onboarding_completed` → `windows_scored` (FVM) | Expected highest drop-off: **step 1 → step 2**, the station-binding bridge, which Section 5.6 flags as a Breaking mental-model delta. Alert if step-2 completion < 85%. Intervention: strengthen the step-2 explanatory copy, tracked as A/B hook `FeatureFlags.stationBridgeCopy` |
| **Decision** | `app_opened` → `window_row_tapped` → `window_armed` | Alert if arm rate on GO verdicts < 25% |
| **North Star closure** | `window_armed` → `window_attendance_confirmed` | Alert if the prompt response rate < 50% — an unanswered prompt means the North Star is unmeasurable, not that the window failed |
| **Monetization** | `paywall_viewed` → `purchase_initiated` → `purchase_completed` | Alert if trial start < 15% of paywall views, or trial → paid < 8% |
| **Trust (inverse funnel)** | `window_armed(verdict: go)` → `window_attendance_confirmed(assessment: worse_than_scored)` | This is the false-GO rate. Alert if > 15% over a rolling 50 windows — this is the single metric that predicts churn in this product |

### 21.3 Feature Flags & A/B Tests

| Flag Name | Variants | Hypothesis |
|---|---|---|
| `FeatureFlags.stationBridgeCopy` | `control` (short copy) / `variant_explanatory` (a diagram plus one sentence about why the station differs from the pin) | "Users exposed to the explanatory station-binding step will complete onboarding step 2 at a rate 10 points higher than control, because Section 5.6 identifies this as a Breaking mental-model delta and an unbridged Breaking delta is the highest-probability abandonment point in the flow." Primary metric: step-2 completion. Guardrails: total onboarding duration must not rise above 120 s median; step-3 completion must not fall. Minimum sample: 400 per variant |
| `FeatureFlags.provenanceOnRow` | `control` (station chip only on Spot Detail) / `variant_row` (station name shown on the Windows row) | "Showing the station on the ranked row will raise arm rate among Coastal Surveyor-type users without lowering median time-to-decision, resolving JTBD conflict JC-001." Primary metric: arm rate. **Guardrail: median time-to-decision must not exceed 10 s** — if it does, the variant loses regardless of arm rate. Minimum sample: 300 per variant |
| `FeatureFlags.defaultHorizonDays` | `control` (7) / `variant_14` (14 for free users) | "A 14-day free horizon raises D7 retention by surfacing more windows, without lowering trial starts, because the paid horizon value is the 10-year planning case, not the second week." Primary metric: D7 retention. Guardrail: `paywall_viewed(context: horizon)` must not fall by more than 20%. Minimum sample: 500 per variant |

> Assignment is persisted in `KeychainKey.experimentAssignments` so it survives reinstall. Assignment occurs at first launch, before onboarding, and is emitted once as `feature_flag_exposure`.
>
> **Error telemetry:** every `error_occurred` event is aggregated by `error_code`. Alert thresholds: `ERR-FCT-001` (MET Norway 403) — **any occurrence at all pages immediately**, because a 403 means our own requests are non-compliant and the service can escalate to a block. `ERR-TID-001` > 20 occurrences in 15 minutes → CO-OPS availability incident. `ERR-OSM-001` > 50 in 60 minutes → switch the default Overpass instance. Any error code > 100 occurrences in 60 minutes → page.

## Section 22 — RETENTION & ENGAGEMENT MECHANICS

> Every mechanism must genuinely serve user goals. Dark patterns are STRICTLY FORBIDDEN. **This app's retention strategy is deliberately unusual: it uses no push-based re-engagement at all** (AP-06). Retention is carried by ambient surfaces the user chose to install and by the product being correct.

### 22.1 Retention Hooks

| Hook | Mechanism | Target Metric |
|---|---|---|
| The window itself | The user's own tide schedule is the trigger. Windows recur on a lunar rhythm, so a user with saved spots has a reason to open the app roughly every 6–12 hours during a good stretch, with no prompting from us. The product's job is to be correct when they arrive | D7 retention > 35% |
| Ambient surfaces (widget + Lock Screen) | The `systemSmall` widget and `accessoryRectangular` Lock Screen widget answer the question without a launch. This *reduces* sessions on purpose — the North Star counts windows acted on, not opens | Widget install rate > 30% of active users; arm-from-widget share > 10% |
| Live Activity | An armed window is present on the Lock Screen for up to 8 hours (R-3.1.2), which is both the utility and the retention mechanism | Live Activity start success > 98% on capable devices |
| Rule refinement loop | The post-window outcome prompt converts a miss into a rule edit. A user whose rules have been tuned three times has a materially better product than a new user, and knows it | Rule-edit rate within 14 days > 45% |
| Provenance | Every numeral carries unit, datum and timestamp (AP-05). A user who checks the app against the official NOAA page and finds them identical does not check again | Qualitative — tracked via beta interviews, not a metric |

### 22.2 Re-engagement Strategy (Day 1 and Day 7)

> ⚠️ **No re-engagement push notification exists.** The only notification the app can construct is `WINDOW_LEAD` for a window the user explicitly armed (R-3.2.1). The Day 1 and Day 7 coverage required by Gate G-13 is delivered by non-push mechanisms, deliberately. Rationale: the user is being asked to trust an alert enough to drive 40 minutes on it; one unrequested notification permanently reclassifies this app's alerts as noise, and the retention gain is not worth the alert channel (AP-06).

| Window | Mechanism | Personalization | Target |
|---|---|---|---|
| **Day 1** | In-app: on the second launch, if no window has been armed, a single dismissible inline card on the Windows tab reads "Arm a window to get a countdown on your Lock Screen" with an "Arm the top window" action. Shown at most once, ever. Plus: the widget, offered once during onboarding step 3 with a "Add widget" instruction card | The card names the user's own top-ranked spot and its verdict | Day-1 arm rate > 20% |
| **Day 7** | Ambient: the widget and Lock Screen widget continue to surface the next window with no app launch required. In-app: on the first launch after day 7, if ≥ 3 windows have been armed, a single inline card offers "Your rules have scored [N] windows. Tune them?" → Rule Editor | Uses the user's own arm count and the spot with the largest gap between predicted and reported outcome | D7 retention > 35%; rule-edit rate > 45% |
| Never | Push notifications of any re-engagement kind; email; in-app interstitials; badge counts | — | Any occurrence is a P0 defect (Section 7.2 guardrail) |

## Section 23 — RELEASE PLANNING & ROADMAP

### 23.1 Milestones (10 Phases)

| Ph | Phase Name | Target Date | Exit Criteria / Quality Gate |
|---|---|---|---|
| 0 | Discovery & Research | 2026-08-10 | JTBD validated against ≥ 5 target-user conversations. Q-001 and Q-002 resolved. Competitive App Store listings re-checked (Q-005) |
| 1 | Requirements Lock | 2026-08-17 | Gates G-01 + G-02 + G-03 + **G-14** GREEN. The three HIG anchors in 0.5.8 re-verified against live pages. Q-003 (iOS 17 coverage) resolved |
| 2 | Architecture Design | 2026-08-24 | Gates G-04 + G-05 GREEN. Domain and data models frozen. Scoring engine implemented as a pure function with 100% branch coverage before any UI exists |
| 3 | Core Infrastructure | 2026-08-31 | Gate G-06 GREEN. All three repositories live with the compliant `User-Agent`, 4-dp truncation, 250 ms CO-OPS spacing, and `Expires`/`If-Modified-Since` caching verified against real endpoints in Charles Proxy |
| 4 | P0 Features | 2026-09-14 | Gates G-07 + G-08 + G-09 GREEN. All 48 P0 ACs passing as `@Test` functions |
| 5 | P1 Features | 2026-09-21 | Gate G-10 GREEN. Rule Editor, Spot Detail curve, widget, subscription code-complete |
| 6 | Native Integration | 2026-09-25 | Gate G-11 GREEN. Live Activity, deep links, widget and the single notification verified on a physical iPhone with the device restarted between tests. String freeze |
| 7 | Accessibility & Polish | 2026-09-29 | Gate G-12 GREEN. VoiceOver audit on device at xSmall and AX5, RTL pseudo-locale pass, chart Audio Graph verified |
| 8 | Analytics & Beta | 2026-10-05 | Gate G-13 GREEN. TestFlight to 25 testers recruited from shore-fishing and clamming communities. Crash rate < 0.1%. **False-GO rate measured over ≥ 50 armed windows** |
| 9 | App Store Submission | 2026-10-09 | All 14 Gates GREEN. Privacy Manifest complete. Screenshots and metadata done. Attribution screens verified against the CC BY 4.0 and ODbL requirements |
| 10 | Launch & Monitor | 2026-10-15 | Live. `ERR-FCT-001` alerting armed before launch, because a MET Norway 403 in production is a compliance incident, not a bug report |

### 23.2 MVP Definition

| MVP Field | Content |
|---|---|
| MVP Hypothesis | "If we ship spot capture with station binding, window derivation, rule-based scoring with three presets, and a Live Activity for the armed window, then Window Chasers will arm and act on at least 1.5 windows per week, leading to a defensible $4.99/month tier bought for the rule engine rather than for a lifted cap." |
| Must Have (P0) | E01-F01 Spot Capture & Station Binding │ E02-F01 Tide Window Derivation │ E02-F02 Rule-Based Scoring & Ranked Verdict │ E03-F01 Live Activity |
| Should Have (P1) | E01-F02 Access Points │ E02-F03 Window Detail & Tide Curve │ E03-F02 Widget │ E04-F01 Custom Rule Editor │ E04-F02 Subscription |
| Won't Have (V1) | Currents, swell, non-US coverage, catch logging, social features, Apple Watch, spot sharing — see Section 7.3 for the reason on each |
| MVP Success Signal | After 2 weeks live: ≥ 100 users have created ≥ 1 spot; ≥ 25% of GO verdicts armed; false-GO rate < 20% (relaxed from the 15% target for the first cohort while the scoring formula is calibrated); D7 > 30%; crash rate < 0.1% |

### 23.3 Product Roadmap

| Phase | Timeline | Features / Objectives |
|---|---|---|
| Phase 1 / MVP | Q4 2026 | All P0 + P1 above. Core value loop complete. First cohort of real users |
| Phase 2 / Depth | Q1 2027 | Tidal currents (`currents_predictions`, max/slack) │ swell via a fourth source │ spot sharing │ rule import/export between users |
| Phase 3 / Surfaces | Q2 2027 | Apple Watch app with Live Activity │ CarPlay "next window" │ Siri/App Intents ("when's the next window at Cove B") |
| Phase 4 / Reach | Q3 2027 | Non-US coverage, blocked on sourcing a tide-prediction service outside CO-OPS with compatible licensing |
| ⚠️ Contingency | If Phase 4 (P0 Features) slips > 2 weeks | **Scope cut, in this order:** (1) drop E03-F02 Widget entirely — the Live Activity carries the ambient surface alone; (2) drop E04-F01 Custom Rule Editor and ship presets-only, moving the Pro gate to spot count + horizon + Live Activity, which weakens but does not break the monetization thesis; (3) reduce presets from 3 to 1 ("Last of the ebb"). **Never cut:** the 12-edge AC coverage on P0, the accessibility contract, or the three API TOS obligations. Fallback: TestFlight-only release to the 25-person beta cohort with a 4-week extension. The PO triggers this rule the moment the Phase 4 date slips by 5 working days, not at the deadline |

### 23.4 App Store Requirements

| Asset | Specification |
|---|---|
| App Name | "TideWindow" (10 chars). Primary keyword "tide" is in the name |
| Subtitle | "Score every tide window" (23 chars). Second keyword slot carries "score" and "window" |
| Description (Short) | Line 1: "Stop cross-reading a tide table, a wind forecast and your own notes." Line 2: "TideWindow scores every upcoming window at your spots against your rules." Line 3: "One ranked go / don't-go list, and a countdown on your Lock Screen." |
| Keywords (100 chars) | `fishing,surf,clamming,shore,noaa,forecast,wind,gust,marine,coastal,slack,ebb,flood,low,minus` |
| Category | Primary: Weather. Secondary: Navigation. Weather is chosen over Sports because the ranking competition in Sports is dominated by catch-log apps we deliberately do not resemble |
| Age Rating | **4+** — reviewed and confirmed: no user-generated content, no web view, no social features, no gambling, no in-app browser. The rating is a conclusion, not a default |
| Privacy Policy URL | Required — must be live before submit, and must state plainly that spot coordinates never leave the device except to the user's own private CloudKit database |
| Support URL | Required — must be live, and the support email must match the contact token in the MET Norway `User-Agent` string |
| Attribution | The App Store description footer carries: "Tide data © NOAA CO-OPS. Weather data from the US National Weather Service and MET Norway (CC BY 4.0). Map data © OpenStreetMap contributors (ODbL)." |

| Screenshot | Copy Formula / Headline (≤28 chars) | Sub-copy (≤40 chars) | Scene / Feature Shown |
|---|---|---|---|
| SS-01 / "Hero" | "Know before you drive out" (25) | "Every window, scored by your rules" | The ranked Windows list in dark mode with three real spots, the top row GO at 82 |
| SS-02 | "Your rules, not ours" (20) | "Stage, gust, direction, cloud, light" | The Rule Editor with the compass arc mid-drag and the live "12 of 20 pass" preview |
| SS-03 | "The window on your screen" (25) | "Live Activity counts down to slack" | Lock Screen with the Live Activity and the Window Band partially filled |
| SS-04 | "Real NOAA numbers" (17) | "Station, datum and time, every value" | Spot Detail with the tide curve, the band, and the station provenance sheet open |

> SS-01 is the highest-ROI slot and is the only one that must be re-shot for each localization. Screenshots are captured in Dark Mode because that is the app's primary appearance (0.5.3).

| Device Sizes Required | Resolution / Export Settings |
|---|---|
| iPhone 6.9" (required) | 1320 × 2868px @ 460ppi — iPhone 16 Pro Max |
| iPhone 6.5" (required) | 1284 × 2778px @ 460ppi — iPhone 14 Plus |
| iPad 13" Pro (universal build) | 2064 × 2752px @ 264ppi |

## Section 24 — RISKS, DEPENDENCIES & ASSUMPTIONS

> Gate G-05: every risk has a concrete mitigation with an owner and a date. Risk Score = Likelihood × Impact (1–5).

### 24.1 Risk Register

| Risk ID | Category | Risk Description | L×I | Score | Concrete Mitigation (Owner, Date) |
|---|---|---|---|---|---|
| RK-01 | Technical | SwiftData CloudKit sync conflict rate rises on spots and rules edited across two devices | 3×3 | 9 | Implement the diff-and-choose conflict UI (ERR-SYN-001) rather than last-write-wins. Two-device conflict test suite before Phase 6. Owner: Dev Lead, 2026-09-25 |
| RK-02 | Technical | iOS 18/19 breaking change in SwiftData or ActivityKit migration | 3×4 | 12 | Track Apple release notes weekly. Migration test suite in CI from Phase 3. Contingency: pin the SwiftData schema version and ship a `VersionedSchema` migration plan from day one. Owner: Dev Lead, 2026-08-31 |
| RK-03 | Deadline | Phase 4 P0 features exceed estimate by > 30% for a solo developer | 4×5 | **20 🔴** | Sprint velocity tracked from Phase 3. Scope-cut plan in Section 23.3 with a defined cut order and a 5-working-day trigger, not a deadline-day trigger. The scoring engine is built and fully tested in Phase 2 before any UI, so the highest-risk logic is never the thing that slips. Owner: PO, from 2026-08-31 |
| RK-04 | App Store | Rejection due to an incomplete or inaccurate Privacy Manifest | 2×5 | 10 | Section 20.4 checklist completed and cross-checked against the actual API usage by a build-time script before submit. TestFlight review pass first. Owner: PO + Dev, 2026-10-05 |
| RK-05 | App Store | Screenshot or description rejection under Guideline 2.3 (accurate metadata) or 3.1.2 (subscription disclosure) | 2×3 | 6 | Review Guidelines 2.3 and 3.1.2 before creating assets; paywall shows price, period and terms without scrolling (E04-F02 AC5). Owner: PO, 2026-10-05 |
| RK-06 | Security | Precise spot coordinates leak via logs, analytics, or the Spotlight index | 2×5 | 10 | `AppLogger` API makes a non-private coordinate log impossible to write; analytics carry no coordinate at any precision; Spotlight indexes name and station only (17.5). Unit test asserts no analytics event schema contains a latitude or longitude key. Owner: Security Lead, 2026-08-31 |
| RK-07 | Business | An incumbent (Windy, Tides Near Me, Fishbrain) ships per-spot rules or a tide Live Activity during the V1 window | 3×3 | 9 | Accelerate FVM and ship the Live Activity in the MVP rather than deferring it. Differentiate on the rule engine and provenance depth, which is a slower thing to copy than a Lock Screen widget. Owner: PO, ongoing |
| RK-08 | Team | Solo developer unavailable mid-project — the single largest structural risk in a one-person build | 3×5 | **15 🔴** | Doc-first: this PRD carries every architectural decision with its rationale, so the project is resumable by another developer without interviewing the author. No undocumented knowledge in the build. Owner: PO, ongoing |
| RK-09 | Business | JTBD conflict JC-001 — the verdict-first surface underserves the Coastal Surveyor persona and the provenance-first surface slows the Window Chaser | 3×3 | 9 | Resolved by design (verdict on the row, provenance one tap down) and validated by A/B hook `FeatureFlags.provenanceOnRow` with a hard time-to-decision guardrail. Owner: PO, 2026-11-30 |
| RK-10 | External API | **MET Norway blocks or throttles the app for TOS non-compliance** — a generic User-Agent, 5-decimal coordinates, or ignoring `Expires` all result in 403 and can escalate to a permanent ban | 2×5 | 10 | Three release-blocking unit tests: User-Agent is non-empty and contains a contact token; every outbound coordinate has ≤ 4 decimals; no request is issued before `expiresAt`. `ERR-FCT-001` pages on *any* production occurrence. If DAU passes 5,000, proactively contact MET Norway before the traffic arrives. Owner: Tech Lead, 2026-08-31 |
| RK-11 | External API | CO-OPS throttles the app under load — the documented behaviour is that CO-OPS limits heavy query volume from a single customer with no published quota | 3×4 | 12 | 250 ms minimum spacing between successive calls (R-2.4.1), 7-day prediction cache, `application=TideWindow_iOS` identifier on every request so CO-OPS can identify and contact us rather than silently throttling. Alert on `ERR-TID-001` clustering. Owner: Tech Lead, 2026-08-31 |
| RK-12 | External API | Overpass public instance load-sheds or becomes unavailable | 4×2 | 8 | Access points are architecturally off the critical path (ERR-OSM-001 degrades one section only). 90-day cache. A configurable instance list allows switching without a release. Owner: Dev Lead, 2026-09-21 |
| RK-13 | Product | **False-GO trust collapse** — users act on a GO verdict, find bad conditions, and stop trusting the app. This is the churn mechanism identified in Section 5.3 | 3×5 | **15 🔴** | Verdict banding is conservative by construction: the hard gust cutoff overrides score (R-2.2.2), tide-only windows can never reach GO (R-2.2.3), and forecast older than 12 h caps at MARGINAL (R-2.5.2). The false-GO rate is a tracked inverse funnel (21.2) with a 15% alert threshold, measured over ≥ 50 armed windows before launch (Phase 8 exit). If it exceeds 20% in beta, the GO threshold rises from 70 to 78 before submission. Owner: PO, 2026-10-05 |
| RK-14 | Product | The scoring weights (0.50 tide / 0.30 wind / 0.20 condition) do not match how users actually weigh these factors | 4×3 | 12 | The weights are stated openly in the Factor Breakdown sheet so users can see and challenge them. Beta cohort is asked to rate 20 windows blind and the results are regressed against the formula at Phase 8. Weights are a single constant in `ScoringUseCase` and changing them is a one-line change with full test coverage. Owner: PO, 2026-10-05 |
| RK-15 | Legal | Attribution requirements for CC BY 4.0 (MET Norway) and ODbL (OpenStreetMap) are not met on the Live Activity and widget surfaces | 2×4 | 8 | Attribution carried in-app on every screen displaying that data (R-4.2.1), in Settings → Data Sources, and in the App Store description. The Live Activity/widget exemption is a deliberate interpretation logged as Q-006 for legal review before submission. Owner: PO, 2026-10-05 |

> Risk Score: ≥15 = 🔴 Critical │ 10–14 = 🟡 High │ 6–9 = 🟠 Medium │ 1–5 = 🟢 Low

### 24.2 Dependencies

| Dependency | Type | Owner / Team | Risk if Delayed |
|---|---|---|---|
| NOAA CO-OPS Data Retrieval API | External API | NOAA CO-OPS | P0 blocked entirely — there is no fallback tide source for V1. Mitigation is the 7-day cache, not a substitute |
| Bundled CO-OPS station index (build-time artifact) | Internal asset | Dev | Station binding fails offline and on first launch. Generated by a script from the CO-OPS Metadata API; must be regenerated monthly |
| MET Norway Locationforecast 2.0 | External API | MET Norway | Scoring degrades to tide-only (R-2.2.3); the product still functions but the verdict never reaches GO, which materially weakens the value proposition |
| Overpass API public instance | External API | OSM community / instance operators | E01-F02 only. No other feature blocked |
| ActivityKit availability on device | Platform | Apple | E03-F01 degrades to arm-without-Activity (E03-F01 AC6). Not a release blocker |
| App Store Connect subscription group configured | Internal | PO | E04-F02 blocked; paywall cannot load products. Must be configured by Phase 5 start |
| App Group container (main app ↔ widget extension) | Internal | Dev | E03-F02 blocked; the widget cannot read cached data |
| Privacy Policy + Support URLs live | Internal | PO | Submission blocked (Section 23.4) |

### 24.3 Assumptions & Constraints

| Category | Assumption / Constraint |
|---|---|
| Business Assumption | Users who already pay for a marine or weather app will pay $4.99/month for a rule engine that replaces a spreadsheet. Must hold for O3; unvalidated until Phase 8 beta (Q-004) |
| Product Assumption | A weighted four-factor score is a good enough model of a decision that experts currently make holistically. Explicitly tested by RK-14's blind-rating exercise |
| Technical Assumption | All three third-party services remain free and key-free through V1. If any introduces registration or pricing, the "no proxy server required" architecture assumption fails and a backend becomes necessary |
| **Technical Constraint (hard)** | **MET Norway TOS:** identifying `User-Agent` with contact info mandatory; coordinates ≤ 4 decimals; `Expires`/`If-Modified-Since` caching mandatory; CC BY 4.0 attribution mandatory. Non-compliance is not a bug, it is a service ban |
| **Technical Constraint (hard)** | **CO-OPS data-length limits:** high/low predictions 10 years, all other prediction intervals 1 year, 6-minute water level 1 month, 1-minute 4 days. `datum` mandatory on all water-level products. Subordinate stations support only `interval=hilo` |
| **Technical Constraint (hard)** | **Overpass:** per-IP slot-based load shedding, no fixed published quota; fair-use guideline of roughly 10,000 requests and 1 GB per day; ODbL attribution mandatory |
| Coverage Constraint | CO-OPS covers US coastal waters and the Great Lakes only. Any spot outside that coverage fails station binding by design (ERR-GEO-001), and the App Store description states the coverage limit in the first screen of text to avoid a misleading-metadata rejection |
| Team Constraint | One developer, 5–6 weeks of build inside a ~9-week calendar. This is the basis of RK-03 and RK-08 |
| Budget Constraint | $0 recurring infrastructure cost — no server, no third-party SDK, no proxy. Fixed costs are the Apple Developer Program fee and domain/hosting for the privacy and support pages |
| Regulatory Constraint | No account and no first-party server means no GDPR controller obligations for user data in V1. Introducing spot sharing (Phase 2) changes this and must trigger a fresh privacy review |

## Section 25 — CROSS-VALIDATION MATRIX

> Gate G-04: every Domain Rule must have ≥1 Data Model field + ≥1 Feature AC + ≥1 AppError case. Any empty cell = Gate FAIL.

| Domain Rule | Data Model Field | Feature AC | AppError Case | Status |
|---|---|---|---|---|
| R-1.1.1 Station Binding by Proximity | `Spot.station`, `Station.latitude/longitude`, `Spot.statusRaw` | E01-F01 AC2, AC3, AC6 | `.noStationInRange(kilometers:)` | ✅ |
| R-1.1.2 Forecast Coordinate Truncation | `Spot.forecastLatitude`, `Spot.forecastLongitude` | E01-F01 AC11 (deep-link prefill truncation), E02-F02 AC6 | `.forecastRejected(reason:)` | ✅ |
| R-1.2.1 Subordinate Station Degradation | `Station.stationTypeRaw`, `Station.supportsContinuousPredictions` | E02-F03 AC4 | `.predictionsUnavailable(stationId:)` | ✅ |
| R-1.2.2 Mandatory Datum | `Station.datum`, `TideExtreme.datum` | E02-F03 AC5 | `.predictionsUnavailable(stationId:)` | ✅ |
| R-2.1.1 Tide Window Derivation | `TideWindow.startAt/endAt/midHeightMeters`, `TideExtreme.timestamp/heightMeters/kindRaw` | E02-F01 AC1, AC3, AC6 | `.predictionsUnavailable(stationId:)`, `.predictionGap(stationId:from:to:)` | ✅ |
| R-2.2.1 Window Scoring Formula | `TideWindow.score/tideFactor/windFactor/conditionFactor`, `WindowRule.*`, `ForecastSample.*` | E02-F02 AC3, AC6 | `.forecastUnavailable` | ✅ |
| R-2.2.2 Verdict Banding + Hard Cutoff | `TideWindow.verdictRaw`, `WindowRule.gustCutoffKnots` | E02-F02 AC3 | `.validationFailed(field:reason:)` (invalid cutoff) | ✅ |
| R-2.2.3 Partial Scoring | `TideWindow.confidenceRaw`, `TideWindow.rationale` | E02-F02 AC2, E03-F02 AC5 | `.forecastUnavailable`, `.forecastRejected(reason:)` | ✅ |
| R-2.3.1 Ranked Ordering | `TideWindow.score/startAt/statusRaw`, `Spot.name` | E02-F02 AC1, AC10, E03-F02 AC3 | `.forecastUnavailable` (partial rows still ranked) | ✅ |
| R-2.4.1 Refresh Fan-Out Deadline | `ForecastSample.fetchedAt`, `TideExtreme.fetchedAt` | E02-F02 AC4, E02-F01 AC10 | `.requestTimedOut(service:)`, `.networkUnavailable` | ✅ |
| R-2.5.1 Forecast Cache Honouring | `ForecastSample.expiresAt`, `ForecastSample.fetchedAt` | E02-F02 AC4 | `.forecastRejected(reason:)` | ✅ |
| R-2.5.2 Staleness Marking | `TideWindow.confidenceRaw`, `ForecastSample.fetchedAt` | E02-F02 AC2, E03-F01 AC2 | `.forecastUnavailable` | ✅ |
| R-3.1.1 Single Armed Window | `TideWindow.statusRaw`, `UserSettings.armLeadMinutes` | E03-F01 AC4, AC5, AC6 | `.windowAlreadyArmed(spotName:)`, `.entitlementRequired(feature:)`, `.liveActivityUnavailable(reason:)` | ✅ |
| R-3.1.2 Activity Duration Cap + Forced End | `TideWindow.startAt/endAt/statusRaw` | E03-F01 AC3, AC10 | `.liveActivityUnavailable(reason:)` | ✅ |
| R-3.2.1 Notification Scope Restriction | `UserSettings.armLeadMinutes`, `TideWindow.statusRaw` | E03-F01 AC5, E03-F03 AC1, AC5 | `.liveActivityUnavailable(reason:)` (arming still succeeds) | ✅ |
| R-4.1.1 Free Tier Spot Cap | `Spot.statusRaw`, `KeychainKey.cachedEntitlement` | E01-F01 (blocked save path), E04-F01 AC4, E04-F02 AC1 | `.entitlementRequired(feature:)` | ✅ |
| R-4.1.2 Planning Horizon | `UserSettings.horizonDays`, `TideWindow.startAt` | E02-F01 AC2, E02-F02 AC1 | `.predictionHorizonExceeded(maximumDays:)` | ✅ |
| R-4.1.3 Downgrade Preserves Data | `Spot.statusRaw`, `WindowRule.isCustom` | E04-F02 AC4 | `.entitlementRequired(feature:)`, `.dataInvalidated(reason:)` (armed window disarmed) | ✅ |
| R-4.2.1 Mandatory Attribution | `AccessPoint.attribution` | E01-F02 AC5, E02-F03 AC5 | `.accessPointsUnavailable` (attribution persists in the error state) | ✅ |
| R-4.2.2 Local Data Retention | `TideWindow.statusRaw/endAt`, `TideExtreme.timestamp`, `AccessPoint.fetchedAt` | E02-F01 AC8, E02-F02 AC8 | `.dataInvalidated(reason:)` | ✅ |

### 25.2 Open Questions Log

| Q-ID | Question | Owner | Deadline | Resolution |
|---|---|---|---|---|
| Q-001 | Is the 6–10 minute / 3–5× weekly manual-workflow cost accurate? It is currently derived from the brief, not measured. Affects Section 1.2 and the entire value proposition | PO | 2026-08-10 | 🔄 Open — validate in ≥ 5 Phase 0 user conversations |
| Q-002 | Exact TAM figures with named sources and years for US saltwater angling, shellfish harvesting and surf participation. Currently order-of-magnitude only. Affects Section 6.1 | PO | 2026-08-10 | 🔄 Open |
| Q-003 | Actual iOS 17+ install-base coverage from App Store Connect Analytics for this category. Affects the Min iOS Target decision in Section 4 | PO | 2026-08-17 | 🔄 Open |
| Q-004 | Is the 3,000–6,000 paying subscribers SOM realistic with zero paid acquisition? Affects Section 6.1 and O3 | PO | 2026-08-24 | 🔄 Open |
| Q-005 | Current App Store ratings, pricing and feature sets for Tides Near Me, Fishbrain and Windy — the Section 6.2 figures were not re-fetched during PRD generation and are tagged assumed. Also re-verify the Section 0.5.2 benchmark claims | PO | 2026-08-10 | 🔄 Open |
| Q-006 | Legal: is omitting inline CC BY 4.0 and ODbL attribution from the Live Activity and widget presentations acceptable, given attribution is carried in the app they open into? Affects R-4.2.1 and RK-15 | PO | 2026-10-05 | 🔄 Open |
| Q-007 | Re-verify the three HIG anchors in Section 0.5.8 against the live Apple pages (they were read from search-result extracts during generation). Blocks G-14 sign-off | Dev Lead | 2026-08-17 | 🔄 Open |
| Q-008 | Do Great Lakes stations, which use `datum=LWD` rather than MLLW and have no tide predictions in the CO-OPS sense, warrant inclusion in V1 at all, or should the coverage claim be US coastal only? Affects R-1.2.2's exception branch and Section 23.4 metadata | PO + Dev Lead | 2026-08-24 | 🔄 Open |

## Section 26 — APPENDIX

### 26.1 Glossary

| Term | Definition |
|---|---|
| MVVM | Model-View-ViewModel: separates UI (View) from business logic (ViewModel) and data (Model). ViewModel does not import SwiftUI |
| Clean Architecture | Four layers: Domain / Data / Feature / UI. Each depends only inward. No UIKit or SwiftUI import in Domain; in this app, no SwiftData import either |
| Repository Pattern | Abstraction between Domain and a data source. ViewModel calls a protocol; the implementation is swappable (SwiftData, network, mock) |
| Protocol-Oriented Programming | Swift paradigm favouring protocol + extension over class inheritance. Enables mock injection and compile-time safety |
| Actor Isolation | Swift Concurrency primitive. `@MainActor` ensures ViewModel updates run on the main thread; `actor` gives data-race-free shared state |
| `ViewState<T>` | Generic enum `.idle \| .loading \| .loaded(T) \| .empty \| .error(AppError)`. Exhaustive switch mandatory — no implicit nil |
| AppRoute | Type-safe navigation enum. Every `NavigationStack` destination is a case with associated values. String routing forbidden |
| AppDependencies | `@Observable` class holding all injected services, provided via `@Environment`. Not a singleton |
| AppMotion | Namespace for animation constants, generated from Section 14. Animations are never defined inline in Views |
| AppError | Typed error enum conforming to `LocalizedError`. Every throw is an `AppError` case — no naked `Error` |
| SwiftData | Apple's native persistence framework (iOS 17+). `@Model` creates a persistent class; `#Predicate` gives type-safe queries |
| ActivityKit | Framework powering Live Activities on the Lock Screen and in the Dynamic Island. Requires a bounded event with a start and an end |
| **Window** | (TideWindow domain term) A contiguous time span derived from a station's tide predictions that matches a rule's stage criteria, at least 30 minutes long. Not a tide extreme — a span between them |
| **Stage / stage fraction** | Position within a rising or falling tide segment, expressed as a fraction from 0.0 (the starting extreme) to 1.0 (the ending extreme). "The last two hours of the ebb" is a stage-fraction range |
| **Slack water** | The period around a high or low extreme when water movement is minimal. Modelled here as ±60 minutes around the extreme |
| **Datum** | The vertical reference surface a water height is measured from. MLLW (Mean Lower Low Water) is the nautical chart datum for US coastal waters; LWD is used for the Great Lakes. **A height without its datum is meaningless** (AP-05) |
| **Harmonic vs subordinate station** | A harmonic station has enough observation history to generate predictions at any interval. A subordinate station's predictions are offsets from a reference station and are available only as high/low extremes (R-1.2.1) |
| **CO-OPS** | NOAA's Center for Operational Oceanographic Products and Services — the authoritative US source for tide predictions and observed water levels |
| **Verdict** | GO / MARGINAL / SKIP, derived from a score by R-2.2.2 with a hard gust override. Never conveyed by colour alone (AP-01) |
| **Confidence** | `.full` (tide + forecast), `.tideOnly` (no forecast — capped at MARGINAL), `.stale` (forecast > 3 h old) |
| **Armed window** | The single window a user has committed to, which drives a Live Activity and the one permitted notification |
| **False GO** | A window scored GO where the user reported worse-than-scored conditions. The primary churn predictor (RK-13) |
| **The Window Band** | The signature moment (0.5.1): the accent band under the tide curve that fills in real time, identical on Spot Detail and the Lock Screen |
| JTBD | Jobs-to-be-Done: "When [context], I want to [goal] so I can [outcome]" — motivation, not demographics |
| North Star Metric | A single metric reflecting core value creation. Here: armed windows acted on per active user per week |
| OKR | Objectives & Key Results. Objective = qualitative and inspiring; Key Results = quantitative and time-bound |
| FVM | First Value Moment — the first moment a user receives core value. Here: the first real scored window, target < 90 s from install |
| TAM/SAM/SOM | Total / Serviceable / Serviceable Obtainable Market |
| Gate | A mandatory checkpoint that must pass before the next phase. 14 gates in this PRD. "Ship and fix later" is a Gate violation |
| Deep Link | A URL scheme (`tidewindow://path`) mapping to an `AppRoute` case. Must work on cold launch |
| Privacy Manifest | `PrivacyInfo.xcprivacy` — required file declaring accessed API categories and collected data types. Missing or inaccurate = rejection |
| OWASP MASVS | Mobile Application Security Verification Standard. Level 1 is the baseline target here |
| WCAG AA | Contrast ratio ≥ 4.5:1 for body text. Minimum compliance target for every release |
| HIG | Apple's Human Interface Guidelines. Three specific rules are anchored in Section 0.5.8 |
| Skeleton View | A loading placeholder. Here, `TideSkeletonView` is the tide curve at zero amplitude — never a spinner (H-07) |
| ASO | App Store Optimization — title, subtitle, keywords and screenshots tuned for search ranking and conversion |
| A/B Test | Controlled experiment with a stated hypothesis, a primary metric and guardrails. Three are defined in Section 21.3 |
| CC BY 4.0 | Creative Commons Attribution 4.0 — the licence on MET Norway data. Attribution is mandatory |
| ODbL | Open Database License — the licence on OpenStreetMap data. Attribution is mandatory |

### 26.2 References

| # | Resource | URL / Location |
|---|---|---|
| 1 | Apple Human Interface Guidelines | https://developer.apple.com/design/human-interface-guidelines |
| 2 | HIG — Live Activities (anchors HIG-01, HIG-03) | https://developer.apple.com/design/human-interface-guidelines/live-activities |
| 3 | HIG — Dark Mode (anchor HIG-02) | https://developer.apple.com/design/human-interface-guidelines/dark-mode |
| 4 | NOAA CO-OPS Data Retrieval API — parameters, products, datums, data-length limits, throttling | https://api.tidesandcurrents.noaa.gov/api/prod/ |
| 5 | NOAA CO-OPS Metadata API — station listings, station types, datums | https://api.tidesandcurrents.noaa.gov/mdapi/prod/ |
| 6 | MET Norway Locationforecast 2.0 documentation | https://api.met.no/weatherapi/locationforecast/2.0/documentation |
| 7 | MET Norway Terms of Service — User-Agent identification, rate limiting, CC BY 4.0 attribution | https://api.met.no/doc/TermsOfService |
| 8 | MET Norway Getting Started — caching, `Expires`, `If-Modified-Since` | https://api.met.no/doc/GettingStarted |
| 9 | Overpass API — OpenStreetMap Wiki | https://wiki.openstreetmap.org/wiki/Overpass_API |
| 10 | Overpass API commons / fair-use guidance | https://dev.overpass-api.de/overpass-doc/en/preface/commons.html |
| 11 | ActivityKit documentation | https://developer.apple.com/documentation/activitykit |
| 12 | SwiftData documentation | https://developer.apple.com/documentation/swiftdata |
| 13 | Swift Concurrency (Actors) | https://docs.swift.org/swift-book/LanguageGuide/Concurrency.html |
| 14 | App Store Review Guidelines | https://developer.apple.com/app-store/review/guidelines |
| 15 | Privacy Manifest files | https://developer.apple.com/documentation/bundleresources/privacy_manifest_files |
| 16 | OWASP Mobile Application Security Testing Guide | https://mas.owasp.org/MASTG |
| 17 | WCAG 2.1 AA Guidelines | https://www.w3.org/TR/WCAG21 |
| 18 | Apple Accessibility (iOS VoiceOver) | https://developer.apple.com/accessibility/ios |
| 19 | Swift Testing Framework | https://developer.apple.com/xcode/swift-testing |
| 20 | Xcode Organizer & Instruments | https://developer.apple.com/documentation/xcode/improving-your-app-s-performance |
| 21 | iOS Claude Code Framework v25.2 (consumes this PRD) | https://code.claude.com/docs |
| 22 | App Store Connect — Analytics | https://appstoreconnect.apple.com |

---

*iOS PRD Ultimate v6.3 · English Edition*
*Senior PO Edition · 28 Sections + Section 0 (incl. 0.5 Premium Aesthetic Direction) · 14 PRD Quality Gates (G-01 → G-14)*
*Generated 2026-08-05 · Mode A (Full Brief) · Phases 0 → 2.5 internal, Phase 2M written to Section 0.5 per v6.3*
