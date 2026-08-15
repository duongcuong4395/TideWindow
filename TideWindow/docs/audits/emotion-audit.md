# TASK_6.0 — Emotion Audit
> Phase 6, run FIRST as the slice requires · 2026-08-14
> Read against `.claude/context/design-direction.md`, per PHASE_6's own header:
> *"re-read the thesis BEFORE polishing; this phase is where direction gets
> quietly sanded off by consistency sweeps."*

## Two of the audit's own remedies would violate this app's direction

The 10 questions carry generic remedies. Two of them are wrong **here**, and
applying them would be the exact sanding-off the phase header warns about.

| Question | Its remedy | Why it does not apply |
|---|---|---|
| **Q1** — "does the screen make the user want to stay?" | *add hero animation / gradient / visual hook* | **AP-03** forbids any photographic, gradient or illustrated background behind a data surface, and any gradient fill under the tide curve. The thesis is "legible at 04:30 on a dimmed screen, not attractive in a screenshot". Also: the app does not WANT the user to stay. The North Star is windows acted on, not sessions — a screen that detains the user is failing. |
| **Q3** — "celebration moment for key achievements?" | *add success animation (checkmark bounce, confetti, glow)* | **AP-04**: "No celebratory motion, ever… Arming a window records a preference; it does not achieve anything." Everything this app emits is a FORECAST, and celebrating an unverified prediction is a trust violation dressed as delight. |

Answered as asked, both are "NO". Answered against the direction, both are
**correct as they stand**. Recorded rather than silently skipped.

## The eight that do apply

| # | Question | Verdict |
|---|---|---|
| Q2 | Every tap acknowledged within 100 ms? | **Yes.** 12 of the feature files call `HapticFeedback`; `PrimaryButtonStyle`/`SecondaryButtonStyle` carry `scaleEffect` + spring + `impact(.light)`, both gated on `AppMotion.respecting(_:reduceMotion:)`. |
| Q4 | Every empty state tells a story and guides the user? | **Yes.** 8 screens use `EmptyStateView`. The two that matter most are written to spec: Spots (E01-F01 AC1, verbatim) and the widget's AC2, which distinguishes "no spots" (actionable, gets a CTA) from "no windows" (not actionable, deliberately gets none). |
| Q5 | List items appear with stagger? | **FIXED.** `Windows`, `AddSpot` and `StationPicker` staggered; **`Spots` did not** — added, capped at `AppMotion.staggerCap` per H-05. `AccessPointSection` deliberately does not: it is a 4-row section inside a scrolling detail screen, not a list the user arrives at. |
| Q6 | Most important action visually dominant? | **Yes**, and repaired twice already this build: the Rule Editor's "More conditions" was a full-width primary-sized button (demoted to a text disclosure), and Onboarding's hero symbol competed with its CTA for the accent (hero moved to `colorPrimary`). |
| Q7 | All text readable at Dynamic Type AX5? | **Yes**, after ~10 fixes found by reading AX5 renders — the station ID split mid-number, the paywall's off-screen CTA, Onboarding's unreachable exits, the widget's overflowing tile. Every `.font(.system(size:))` remaining is an **SF Symbol**, not text: 44pt/28pt in the empty and error states (AC1 specifies 44), 56pt for the onboarding hero, 64pt in the DEBUG unknown-screen diagnostic. |
| Q8 | Navigation intuitive without tutorial? | **Yes.** Three tabs, one push depth to the signature screen. Onboarding exists but is one screen with a skip, not a tutorial. |
| Q9 | Loading states better than a spinner? | **Yes.** Every content surface uses `TideSkeletonView`. Two `ProgressView()` remain and both are sanctioned: inside `PrimaryButtonStyle` and inside the Add Spot search field — H-07 permits a spinner **inside a control**, never for content. |
| Q10 | Transitions physically natural (spring not linear)? | **Yes, with one deliberate exception.** Everything uses `AppSpring.*`. `AppMotion.windowBandFill` is linear and non-interruptible **by design** — it represents elapsed clock time, and a spring there would misrepresent the clock. Recorded in the direction's Signature Moment section. |

## Findings

### 1. The anti-patterns were enforced by nobody — now by tests

`design-direction.md` lists seven anti-patterns and says a violation of AP-05 is
"a P0 defect, not a polish item". Not one of them had a check.
`AntiPatternTests` now reads the source for AP-01 (no traffic-light verdict),
AP-02 (no border + shadow), AP-03 (no gradient behind data), AP-04 (no
celebratory motion) and AP-07 (monospaced digits). Source-reading is crude and
it is the only thing that CAN fail: an anti-pattern is a rule about what must
not appear, and no runtime assertion observes the absence of a gradient.
Negative-controlled — injecting `successBounce` and `AppColors.success` fails
two of them.

`AppMotion.successBounce` is a special case worth stating. `AppMotion.swift` is
GENERATED from the PRD's §14 motion table, so the token exists and hand-deleting
it would fail `gen-motion-tokens.sh --check`. The enforceable claim is therefore
not "the token is absent" but "nothing uses it" — which is what the test
asserts, and which is true.

### 2. AP-05's enforcement component was never built — OPEN

> "**No numeral reaches the screen except through `MeasurementText`**, which
> binds value + unit + datum + observation time into one accessibility element.
> A bare '1.2' anywhere is a P0 defect, not a polish item."

**`MeasurementText` does not exist.** Zero occurrences in the codebase.

The INTENT is satisfied in the places that matter most, by hand:
`SpotDetailView.readoutColumn` combines value + unit + datum + time into one
element with `.accessibilityElement(children: .combine)`, and `StationRow` does
the same for id + datum + distance. But it is ad-hoc and local — nothing stops
the next numeral being written bare, which is precisely what the component was
specified to prevent by making the styled form the path of least resistance.

**Deliberately left for TASK_6.1** (`ui-consistency-audit`), whose action is
"extract any repeated UI to a Component". Extracting `MeasurementText` and
migrating every numeral site is that task's job, not this one's. Recorded here
so it cannot be lost between them.

---

# TASK_6.1 — UI consistency audit (2026-08-15)

## Technical sweep: already clean

| Check | Result |
|---|---|
| `Color()` literals | **0** |
| `.font(.system(…))` | 4, **all SF Symbols**, not text — 44pt/28pt in the empty and error states (E01-F01 AC1 specifies 44), 56pt onboarding hero, 64pt DEBUG diagnostic |
| Hardcoded durations / springs | **0** — every animation goes through `AppMotion` |
| Hardcoded padding / radii | **0** — `Spacing` and `AppTheme.Radius`; FW-11 PASS |
| `AnyView` | **0** |
| `@StateObject` / `ObservableObject` | **0** |
| String-based `NavigationLink` | **0** (the one grep hit is a comment in `AppRoute.swift`) |
| `ForEach` without stable ID | **0** — five hits all iterate `Identifiable` collections |
| `body` over 150 lines | **0** — measured by brace-matching each `var body`, not by file length. `AddSpotView` is 557 lines total but well extracted |

## View refactor sweep

**AP-05's component finally exists.** `MeasurementText` binds value + unit +
datum + observation time into ONE accessibility element. Spot Detail's height
and gust readouts now go through it; VoiceOver reads *"0.2 metres above MLLW,
observed 00:06"* instead of landing on a bare "0.2" and requiring two more
swipes to learn what it measures. Units are spelled out because VoiceOver reads
"m" as the letter and "kt" as "kaytee".

Five tests assert what the rule is actually about — that a height carries its
datum in BOTH channels, that the datum follows the station (LWD, not a
hardcoded MLLW), that a gust says nothing about a datum it does not have, and
that the observation time renders in the STATION's zone rather than the
device's. A sixth, in `AntiPatternTests`, asserts the signature screen uses the
component at all.

**The score deliberately did NOT move.** A score is derived and dimensionless;
wrapping it in `MeasurementText` would attach a provenance it does not have, and
§5.6 already puts its justification one tap away.

**The GATE 8 exception was honoured.** `TideCurveCanvas` and `WindowBandShape`
are single-use by construction and the direction records that this sweep must
not merge them into a generic chart or progress component. They were left alone.

## Not done, and why

`readoutColumn` still exists in `SpotDetailView` — it renders the SCORE, which
is not a measurement. Deleting it to "finish the migration" would have forced
the score through a component built for a different kind of value.

---

# TASK_6.2 — dark mode verify (2026-08-15)

## The finding was in the asset catalog, not the renders

Every semantic token — 12 of them — already carried an "Any, Dark" appearance
pair, and every screen had been captured and read in both appearances
throughout the build. The defect was in the one colorset nobody looks at.

**`AccentColor` shipped EMPTY.** No colour values at all, so SwiftUI fell back
to the system default: the tab-bar selection, every `Link`, the back chevron and
the `+` all rendered in **iOS blue** — a colour that appears nowhere in this
app's palette — while `design-system.md` explicitly assigns *"NavigationBar
tint, links"* to `colorPrimary`.

This is why it survived twelve screens of visual verification: system blue on
system chrome looks like a decision until you check what the decision was.

Populated with the palette's own pair (`0B5C7A` light / `4FC3E8` dark), which
`contrast-check.sh` already measures against the background at **7.04:1** and
**9.32:1**. Verified on Settings, Paywall and Data Sources in both appearances.

On the paywall it also removed a competitor: with the legal links no longer in
bright system blue, nothing contests the amber CTA.

## Made enforceable

`DarkModeTests` reads the asset catalog and asserts that **every** colorset has
a dark variant, and that `AccentColor` defines both appearances. A colorset with
only a universal entry renders identically in both modes — nothing crashes and
nothing looks obviously wrong; it simply is not dark mode. Negative-controlled:
emptying `AccentColor` fails both tests.

## Not applicable

Zero imagesets in the catalog. The app ships no raster art — every symbol is an
SF Symbol, which adapts on its own. That is a consequence of AP-03 (no
photographic or illustrated backgrounds), not an oversight.

---

# TASK_6.3 — accessibility audit (2026-08-15)

## FW-6 PASS. H-04 fully satisfied.

Every animation goes through `AppMotion.respecting(_:reduceMotion:)`, and the
three that call `withAnimation` directly are each explicitly guarded:

- `TideSkeletonView` — `guard isAnimating == false, reduceMotion == false`, so
  the skeleton is static under Reduce Motion rather than shimmering.
- `ShakeOnError` — returns before animating; the error is already carried by
  copy and a haptic, so motion is the redundant channel and the one to drop.
- `WindowRow.fillTrack` — sets the bar to its final width instantly, per DV-03,
  because AC7 and §14's named fallback for `verdictReveal` both require exactly
  that. A generic fallback contradicting the token's own is the wrong kind of
  consistency.

The single `UIAccessibility.isReduceMotionEnabled` hit is in a COMMENT in
`AppMotion.swift` explaining why not to use it.

## The RTL sweep, deferred since F-004 — now done

Forced with `-AppleTextDirection YES -NSForceRightToLeftWritingDirection YES`.
Launching under `-AppleLanguages '(ar)'` alone does NOT mirror: the app has only
English strings, so iOS keeps LTR — a locale argument that silently proves
nothing, which is worth knowing before trusting one.

| AC | Requirement | Result |
|---|---|---|
| **F-008 AC6** | compass does NOT mirror, labels do | **PASS.** Layout mirrors — Save/Cancel swap, labels right, steppers left, segmented order reverses — while the dial keeps N top, **W left, E right**. The `.environment(\.layoutDirection, .leftToRight)` pin works. A mirrored dial would turn a NW preference into NE: a wrong answer, not a layout artefact |
| **E02-F02** | Windows list mirrors | **PASS.** Names right, times left, tabs reversed, score tracks fill right-to-left — correct for a reading-direction quantity |
| **E01-F01 AC12** | flow mirrors, map does not | **PASS** for the mirroring half |

## And a §5.4 gap the RTL work exposed

Spot Detail's bracketing extremes were drawn as **bare dots**. §5.4 and the
Signature Moment section both require them shown *"with their published times
and heights, because the window is DERIVED from them and the user is being
taught that"*. A dot marks a place; it teaches nothing.

They are now labelled — `00:06 · 0.2 m`, `06:06 · 1.8 m`, in the STATION's zone
per R-2.3.1. That also resolves the RTL question it surfaced: the tide curve
deliberately does NOT mirror (DV-05), because NOAA publishes every chart
left-to-right and the thesis is that this app is checkable against that page and
wins. Mirroring would make the artifact disagree with the source. The cost is
that direction is no longer implied by layout — which the labels now carry.

Three captures to place them: clamping drew the peak's label on the curve
stroke, auto-flipping put it across the descending flanks, and the fix was
reserving headroom in the plot area so a high never sits at the canvas edge.

---

# TASK_6.4 — writing for interfaces (2026-08-15)

## The audit's own "celebratory success" rule, rejected again

*"Success: celebratory ('Saved!' 'Done!' 'All set!')"* is the third generic
remedy this phase has prescribed that AP-04 forbids: **"No celebratory motion,
ever… Arming a window records a preference; it does not achieve anything."** The
copy follows the same rule as the motion. Saving a rule says nothing; the
preview already showed the user what changed.

## Two defects the STRING audit found in the UI

An orphaned key is not dead weight — it is what an **unbuilt affordance** looks
like from the catalogue's side. Sweeping for orphans found two.

### 1. There was no way to disarm a window

`spot_detail.disarm` was orphaned. `ArmWindowViewModel.disarm()` has existed and
been tested since F-004 — and **nothing in the app called it**. The Arm button
said "Arm Window" whether or not the window was already armed. A user could
commit to a window and had no way to take it back short of letting it expire.

The button now toggles, and the first-time explanation gives way to *"Armed. The
countdown is on your Lock Screen."* once the countdown itself is the model.

### 2. VoiceOver could not tell an armed window from any other

`windows.armed.marker` was orphaned because the glyph carried
`.accessibilityHidden(true)`. That symbol is the ONLY thing distinguishing an
armed row — R-2.3.1 pins it to position 1, but position is not announced. A
decorative symbol may be hidden; a load-bearing one must be labelled.

## And developer copy that shipped

`ScaffoldPlaceholder` renders **"Phase 3 scaffold — screen not built yet"** and
was not `#if DEBUG`. Any route falling through reaches it — today `.accessPoints`,
tomorrow whatever is added without wiring. DEBUG keeps the loud diagnostic
because FW-16 must never mistake it for a designed screen; RELEASE now says
"Not available yet · This part of TideWindow isn't ready in this version."

## The Live Activity's hardcoded English is gone

`"gust \(x) kt \(dir)"` and `"\(height) m \(datum)"` were literals. They had no
catalogue to move into until F-007 shared one with the extension. Now
`activity.gust.format` and `activity.height.format`, the latter binding value +
unit + datum as one string — AP-05 on the surface where a naked number is least
checkable.

## Consistency

- **"Add a Spot" vs "Add a spot"** on the same action, two screens. Aligned to
  E01-F01 AC1's verbatim copy.
- **Three keys for retry, two spellings** ("Retry" / "Try Again"). Consolidated
  to one key, `common.retry.button` = "Try Again", used by seven screens —
  actionable beats terse, and one key is how the two spellings stop recurring.
- **28 orphaned keys removed.**

## A test that verified copy no user could reach

`LocalizationTests.emptyStateCopyResolves` asserted `windows.empty.no_spots.*` —
a key family `WindowsView` does not use and never did; it renders
`windows.no_spots.*`. The test passed because the keys RESOLVED, not because the
screen showed them. Corrected to assert the strings actually rendered, plus that
the two different empty states do not offer the same CTA.

Three tests now enforce this task: no orphaned strings, error copy that is not a
status report, and one spelling per action.

---

# TASK_6.5 — animation polish (2026-08-15)

## The celebratory remedy, rejected a fourth time

*"Success action → scale bounce (1.0→1.15→1.0) + checkmark + .success haptic"*.
AP-04 again: **"No celebratory motion, ever… Arming a window records a
preference; it does not achieve anything."** Everything this app emits is a
forecast; a bounce on an unverified prediction is a trust violation dressed as
delight. `AntiPatternTests` already fails on `successBounce` appearing anywhere.

## What was audited, and what it found

| Spec item | State |
|---|---|
| Every Button → `scaleEffect` + `buttonPress` + haptic | **Satisfied where it applies.** `PrimaryButtonStyle`/`SecondaryButtonStyle` carry all three. The five unstyled `Button`s are text buttons inside `List` rows and a banner, where iOS supplies the press highlight — UX-3 requires the system control, and a bespoke scale inside a `List` row fights the row's own highlight |
| Every Toggle → spring state change | **N/A.** Zero toggles in the app |
| Pull-to-refresh natural | **Satisfied.** `.refreshable` on both list screens; the system gesture |
| Every List → stagger | **Satisfied.** Windows, Spots, Add Spot, Station Picker; capped per H-05 |
| Every Sheet → `AppSpring.modal` | **Deliberately NOT overridden.** UX-4: "default iOS spring (never custom `.move(edge:)` on sheet)". All 10 sheets are system-presented |
| Screen appear → meaningful entry | **Satisfied by the system push** plus list stagger. UX-4: "use default NavigationStack transition (never custom push animation)" |
| Error → ±8pt × 3 + `.error` haptic | **Satisfied exactly.** `ShakeOnError` is 8pt over 3 cycles, matching PRD §14 — now asserted, because the token carried only the DURATION and nothing checked the displacement |

## The distinction worth enforcing

Four `.success` haptics exist, on: rule saved, outcome submitted, spot saved,
purchase completed. Every one is a **write** the user initiated and completed.

Arming is not among them — it uses `impact(.medium)`. That is exactly AP-04's
line: a `.success` notification is the system's "you completed something"
signal, and arming completes nothing, because the window has not happened yet.
It is acknowledged, not congratulated.

That is now a test, negative-controlled: swapping arming's impact for a success
notification fails it.

---

# TASK_6.6 — string catalogue audit (2026-08-15)

Largely pre-empted by TASK_6.4's orphan sweep, which checked catalogue → code.
This task closes the OTHER direction and makes both enforceable.

| Check | Result |
|---|---|
| Keys referenced in code with no catalogue entry | **0** of 255 |
| `NSLocalizedString` anywhere | **0** |
| Hardcoded English in a View body | **0** — the last two (the Live Activity's gust and height) moved in 6.4 |
| Destructive confirmations naming the consequence | **Pass** — "Discard" / "Keep Editing", never "OK" |

A missing key is the one localisation failure that is invisible in code review
and unmissable on screen: the user sees `windows.empty.headline` where the
sentence should be. Now a test, negative-controlled by renaming a key at one
call site.

## Copy items already settled

- **Buttons verb-first** — audited in 6.4; "Add a Spot", "Move the pin",
  "Restore Purchases", "Place my first spot", "Disarm".
- **Errors actionable** — tested in 6.4: no key may read "Error" or "Failed".
- **Onboarding benefit-led** — "Pick the water you actually fish", not "This app
  scores tide windows".
- **Loading informative** — there is no loading COPY at all. Every content
  surface uses `TideSkeletonView`, which Q9 prefers to a spinner with a label.
- **"Success moments: celebratory"** — rejected for the FIFTH time this phase.
  AP-04 governs copy as it governs motion.

---

# TASK_6.7 — visual verification sweep (2026-08-15)

**14 screens PASS FW-16. One is FIX REQUIRED, deliberately.** Baselines set for
all 14, so a later consistency sweep that sands off the direction shows up as a
pixel delta rather than slipping through as "refactored for reuse".

## Add Spot, where the sweep earned its place

Two defects, both AX5, both functional rather than cosmetic:

1. **The map vanished.** Step 1's entire interaction is "tap the map to drop a
   pin", and the map was sized `maxHeight: .infinity` — take what is left. At
   AX5 the expanded text left nothing, so it rendered at ZERO height. The screen
   instructed the user to tap something that was not there. It now has a
   `minimumMapHeight` floor, and step 1 scrolls like steps 2 and 3 already did.
2. **Fixing that exposed the next one.** The pinned CTA had no background, so
   the newly-scrolling text rendered straight through "Next" — both unreadable.
   `.bar`, the same fix the paywall and onboarding needed.

The step caption is also dropped at accessibility sizes: the headline already
asks the question, so it was the redundant line consuming the map's space.

## accessPoints — recorded as FIX REQUIRED, not passed

`.accessPoints(spotId:)` is the one route still in
`RootView.unresolvedRoutes`, and its capture is the proof: it renders the DEBUG
scaffold, exactly as declared. Marking it PASS would record a placeholder as a
designed screen — the precise failure FW-16 exists to prevent, and the reason
`ScaffoldPlaceholder` is deliberately ugly.

It also confirms TASK_6.4's fix: that developer copy is now DEBUG-only.

## Provenance, stated rather than implied

Three screens — factor breakdown, rule editor, onboarding — carry verdicts
formed when their four renders were opened in the task that BUILT them. They
were re-captured here; the only pixel delta since is TASK_6.2's `AccentColor`
tint, which was read in both appearances on three other screens and affects
system chrome alone. Their manifests say so explicitly rather than implying a
re-read that did not happen.
