# Known Issues — iOS Project
> Maintained by @memory-manager. Do NOT delete resolved issues — move to Resolved section.

## Critical (P0)
_None yet_

## High (P1)
_None yet_

## Medium (P2)
_None yet_

## Resolved
_None yet_

## FW-4 (Force-Unwrap Ban) — regex has both a false positive and a false negative
Found 2026-08-11, Phase 3 TASK_3.3. Verified on a 6-file scan of `TideWindow/`.

- **False positive**: flagged `guard !path.isEmpty else` in `App/AppRouter.swift:44`.
  That `!` is boolean negation, not a force-unwrap.
- **False negative, and the serious half**: the same scan did NOT flag three real
  force-unwraps in `App/AppRoute.swift` of the form `UUID(uuidString: "…")!`.
  The pattern appears to match `!` followed by an identifier while missing `)!`.

Net effect: the gate can fail a clean file for negation while passing a file that
genuinely force-unwraps — so a green FW-4 is not evidence of zero force-unwraps.

Worked around in this project rather than exploited: `AppRouter.pop()` now reads
`guard path.isEmpty == false`, and the fixtures use the non-failable `UUID(uuid:)`
byte initialiser. Both are honest fixes; neither depends on the regex.

Fix upstream: match a force-unwrap as `!` NOT preceded by whitespace/`(`/`,`/start
and NOT followed by `=`, i.e. postfix position — and exclude `!=`.

## security-scan.sh scans a DIFFERENT APP's binary and reports findings for it
Found 2026-08-11, Phase 3 TASK_3.6.

Run from the TideWindow project root, the scan printed:

    ℹ️  Scanning auto-discovered binary (Release-iphoneos):
        .../DerivedData/AhApp-erubdovvtfuluacovootrrvifqgi/Build/Products/Release-iphoneos/AhApp.app
    🔍 Binary Security Scan: AhApp
    ❌ Stack protection NOT found

`AhApp` is an unrelated project. TideWindow has never been built for
Release-iphoneos, so the correct outcome was INCONCLUSIVE (78) — "no binary to
scan" — not a confident ❌ about someone else's app.

This is the same failure shape as the v26.1 F-02 bug, where ui-visual-capture.sh
screenshotted whatever the simulator had on screen (Apple's Settings) and
reported PASS: a check that cannot find its subject substitutes a stranger and
reports on that. A red ❌ here is as untrustworthy as a green ✅.

Fix: the auto-discovery must filter DerivedData by the CURRENT project name
(`$SCHEME` / the .xcodeproj basename) and exit 78 when no matching product
exists, rather than globbing DerivedData and taking the first hit.

Until fixed: do not read security-scan.sh output for this project unless the
banner names TideWindow.

## prd-slice-diff ledger maps PRD sections by the OLD hardcoded numbering
Found 2026-08-11, Phase 3.5.

TASK_3.4 amended PRD §14.3 (Motion Language). The advisory logged was:

    .claude/context/nfr-security.md   ## Section 14 — MOTION LANGUAGE & EMOTION CONTRACT

It named the right SECTION and the wrong SLICE. In this PRD §14 is the Motion
Contract, which lives in `design-system.md`; `nfr-security.md` holds §19–§20.
The ledger is using the framework's legacy assumption that "PRD Section 14 =
Security Contract" — which is precisely the stale hardcoded numbering that
`prd-contract-check.sh` and `.prd-section-map.md` were built to eliminate.

Consequence: acting on the advisory verbatim regenerates a slice that did not
change while leaving the one that did change stale — a silent context drift in
the direction that matters, since design-system.md is what Phase 4 reads for
motion tokens.

Fix: `scripts/lib/prd-slice-diff.sh` should resolve the changed heading through
`.claude/context/.prd-section-map.md` rather than a built-in section→slice table.

Handled here by regenerating `design-system.md` (the slice that actually contains
§14) and clearing the ledger.

## Phase 4 feature rows were invisible to the /go scheduler (self-inflicted, fixed)
Found 2026-08-11 on resuming after Phase 3.5. Severity: would have skipped the
entire feature phase silently.

/go SECTION 2.1 selects the next task with:

    awk '/^## PHASE [0-9]/{phase=$3} phase && /⏳ PENDING/ && /^\| (F-)?[0-9]/ {...}'

At /init-prd STEP 4 the Phase 4 rows were written with the PRD's own feature ids
(`| E01-F01 |`). Those start with a letter that is not `F-`, so they do not match
the pattern. The scanner walked from Phase 3.5 straight to Phase 5 and reported
`NEXT_PHASE: 5` — all ten P0/P1/P2 features unreachable, no error, no warning.

This is the same failure class as the framework's own F-01 note ("a task with no
row is a task that never runs"), except the rows existed and simply could not be
matched. gen-progress.sh's placeholder used `F-001`, which was the signal that the
id format is load-bearing rather than cosmetic — worth heeding next time.

Fixed by renumbering to F-001…F-010 and keeping the PRD id in the Name column so
traceability to PRD Section 11 survives. Verified: the scanner now returns
NEXT_PHASE 4 / NEXT_TASK F-001, and all 10 rows match the pattern.

General lesson for this framework: PROGRESS.md is not documentation, it is the
schedule. Any id written into it must satisfy the scheduler regex, and the cheap
check is to re-run the SECTION 2.1 awk after editing the file.

## PRD E01-F01 AC2 cites a station that does not exist, and is not the nearest
Found 2026-08-11, Phase 4 F-001, by building the bundled index from the real
CO-OPS metadata API (3,499 tide-prediction stations).

AC2 asserts: pin at 37.8199, -122.4783 -> step 2 shows
"Point Bonita, CA (9414815) · 4.1 km".

Against the live index, three things are wrong:

1. **Station 9414815 does not exist** in `stations.json?type=tidepredictions`.
   The real Point Bonita is **9414906** "Point Bonita, Bonita Cove", a
   SUBORDINATE station (so R-1.2.1 capability degradation applies to it).
2. **Point Bonita is not the nearest station to that pin.** Nearest is
   **9414290 SAN FRANCISCO (Golden Gate)** at 1.86 km — a Reference/harmonic
   station. R-1.1.1 says "Default selection = nearest", so a CORRECT
   implementation shows San Francisco, not Point Bonita.
3. The stated distance 4.1 km does not match either: Point Bonita is 4.37 km.

Nearest four to the AC2 pin, computed with R-1.1.1's own haversine + radius:

      1.86 km  9414290  SAN FRANCISCO (Golden Gate)   (R/harmonic)
      2.98 km  9414806  Sausalito                     (S/subordinate)
      4.37 km  9414906  Point Bonita, Bonita Cove     (S/subordinate)
      5.18 km  9414819  Sausalito, Corps of Engineers Dock (S)

Consequence: AC2 cannot be satisfied by a correct implementation. The dangerous
failure here is fixing it the wrong way — hardcoding the expected string, or
special-casing the station — which would make the test green while breaking
R-1.1.1 for every real user.

DECISION TAKEN: implement R-1.1.1 correctly (nearest-first, real index) and
write the test against the REAL nearest station. AC2's illustrative station name
and id are treated as PRD prose in need of correction, NOT as a requirement.
Flagged for the PO alongside Q-001..Q-008; the PRD text should be updated to
9414290 / 1.86 km, or the pin moved if Point Bonita was the intended teaching
example (it is subordinate, which would also exercise R-1.2.1 — plausibly why it
was chosen).

Also affected: the fixture station id in ScreenIdentifier/prototypes was
"9414815", copied from this AC. Updated to 9414290.

## Rule-preset THRESHOLDS are a V1 product decision the PRD does not state
Decided 2026-08-11, Phase 4 F-001 STEP 4. Needs PO confirmation.

PRD Section 5.3 names three onboarding presets — "Last of the ebb", "Deep minus
tide", "Dawn glass-off" — and requires that each is "stated in plain language
with the exact thresholds visible". It never states what those thresholds ARE,
and a preset without values cannot score anything.

Shipped values, chosen to be defensible and to exercise different parts of the
R-2.2.1 formula rather than to be three variations of one shape:

  Last of the ebb  falling, stageFraction 0.60-1.00, gustComfort 12, gustCutoff 20
  Deep minus tide  lowSlack, heightMax 0.0 m MLLW,   gustComfort 15, gustCutoff 22
  Dawn glass-off   any stage, light .day, cloudMax 40, gustComfort 8, gustCutoff 14

These are visible to the user in the step-3 list, so a wrong value is a wrong
promise, not just a wrong default. Confirm or replace before the beta cohort —
the false-GO rate guardrail (Section 7.2, <15%) is measured against whatever
these end up being.

## PostToolUse view-authoring hook cannot resolve its own gate-prompt path
Seen repeatedly on 2026-08-11 (Phase 3.5 and Phase 4 F-001). Non-blocking to the
build, but the hook aborts the turn each time.

The hook reports: "Cannot access .claude/gates/prompts/view-authoring-check.md —
the file path is relative and cannot be resolved from the current context."

The file EXISTS at that path. The hook resolves it relative to a cwd that is not
the project root — first observed right after a Bash call had left the shell cwd
inside TideWindow/Resources/Assets.xcassets, and again later with cwd elsewhere.

Effect: the authoring-time aesthetic check never actually runs, so the rubric in
view-authoring-check.md — which is the ONLY judgment-shaped check that fires at
write time rather than at Phase 6 — is silently inert. Every View written so far
has been checked by hand against design-vocabulary.md instead.

Fix: the hook should resolve the prompt against $CLAUDE_PROJECT_DIR (or the
settings.json hook cwd) rather than a bare relative path.

Worth doing: on F-001 the manual application of that rubric caught a real
violation (an accent-tinted map pin competing with the accent CTA) that the
inert hook would have missed.

## Test suite was flaky under xcodebuild parallel testing (fixed)
Found 2026-08-11, Phase 4 F-001 STEP 5.

With `parallelizable: true` on the unit-test target, roughly 10 of 59 tests
failed per run, in a DIFFERENT set each time. The tell was
`earthRadiusIsSpecified()` — it compares two constants and cannot fail on logic.
Others in the failing sets touched `Bundle.main`: StationIndex.json,
Localizable.xcstrings, `Bundle.main.bundleIdentifier`.

Cause: xcodebuild runs the suite across CLONED simulators, while Swift Testing
already parallelises in-process. The clones bought little and made bundle-backed
tests non-deterministic.

Serially: 59 tests, 8 suites, 0 failures, 0.33 s. Set `parallelizable: false` in
project.yml with the reasoning inline; verified with two consecutive default runs.

The reason this mattered more than the runtime: a flaky suite trains everyone to
re-run until green, and that is exactly how a genuine regression gets waved
through. It also cost real diagnostic time here — a scattered failure set was
first misread as the host app crashing on launch.

## gen-motion-tokens.sh hardcoded the reduce-motion fallback (fixed)
Found 2026-08-11, Phase 4 F-001 AC7.

The generated `AppMotion.respecting(_:reduceMotion:)` emitted:

    reduceMotion ? .easeInOut(duration: 0.15) : preferred

PRD §19.4 specifies the reduce-motion alternative at `AppDuration.fast`, which
for this PRD is 0.18s (0.20s at the reference baseline). So the one function that
implements H-04 — the accessibility affordance — used a number that appears
nowhere in the contract.

This is the same class of defect as v26.1 F-05 (four contradictory hand-written
motion tables), inside the very file written to abolish it. It survived because
it was small: a 30 ms discrepancy in an accessibility fallback is not something
a reviewer notices, and no gate compared it to anything.

Fixed by emitting the derived token instead of a literal, so it stays correct for
every PRD rather than one. Pinned by MotionTokenTests, which also pins the
derived durations (fast 0.18 not baseline 0.20), the H-05 stagger constants, and
that windowBandFill is linear.

Second generator defect found in this project; the first was windowBandFill being
underivable. Both were invisible until something read the generated output
against the PRD rather than trusting that generation implies fidelity.

## F-001 step 1 is missing the §16.3 search field, and it is not cosmetic
Found 2026-08-11 by driving the app, not by reading the spec.

PRD §16.3 Focus specifies TWO fields on Add Spot step 1:

    "Add Spot step 1 — spot name field: .focused on appear, .submitLabel(.next)
     → SEARCH FIELD, .textInputAutocapitalization(.words) …
     Search field: .submitLabel(.search), .keyboardType(.default),
     .autocorrectionDisabled(true) (place names)"

Only the name field was built. The consequence is visible on device: when
location permission is denied — AC5's own path, and the default in a fresh
simulator — the map opens at CONTINENTAL zoom, where one pixel is tens of
kilometres. Placing a pin within R-1.1.1's 40 km binding radius by tapping is
impractical. Every attempt landed hundreds of km offshore or inland, and the app
correctly refused each one.

So AC5 ("search and manual pin placement remain fully functional") is only half
satisfied: manual placement works, search does not exist. The two were specified
together because the map alone is not a usable input at that zoom.

Fix: add the search field with MKLocalSearch, per §16.3. Until then a
location-denied user has to pinch-zoom from continent scale to find their spot,
which is a poor first-run experience on the exact path AC5 describes.

Related: this also blocked device verification of AC10. Driving the flow by
coordinate taps is unreliable at continental zoom. The right tool is an XCUITest
with accessibility identifiers, not blind taps.

## The PRD's MET Norway endpoint (`/compact`) does not carry gust
Found 2026-08-11 while writing `MetNoForecastRepository`, before any code
depended on it.

PRD §4 (line 484), §9 (line 951) and §20.3 (line 1590) all name
`https://api.met.no/weatherapi/locationforecast/2.0/compact`, and §4's rationale
for choosing MET Norway is "free global **wind/gust/cloud** with no key".

`wind_speed_of_gust` is not in `compact`. MET Norway's data model lists it as a
`complete`-only field (verified 2026-08-11 against
https://docs.api.met.no/doc/locationforecast/datamodel — compact carries
air_pressure_at_sea_level, air_temperature, cloud_area_fraction,
relative_humidity, wind_from_direction, wind_speed, symbol_code,
precipitation_amount; gust is not among them).

This is not a missing nice-to-have. Gust is where the product's wind judgment
lives:

  - `WindowRule` states its thresholds as `gustComfortKnots` / `gustCutoffKnots`
  - R-2.2.2 makes the gust cutoff a HARD verdict override — `speedFactor == 0`
    forces `.skip` whatever the tide did
  - §5.6's rationale string is literally "Falling tide, gust 9 kt from NW"
  - §0.5.1 borrows Windy's linked scrubber for "tide height, wind, **gust** and
    cloud readouts"

On `/compact` every sample's gust would be nil, so
`ScoringUseCaseImpl.speedFactor`'s `?? windSpeedMps` fallback would fire on 100%
of samples. The app would then label sustained wind as gust — on the number the
user makes a go/no-go call on, for a decision that involves driving to a
coastline. That fallback was written for the real omission case: gust is absent
past +60 h even on `/complete`, which is days 3–7 of our 7-day horizon.

Implemented against `/complete`. Same host, same TOS, same key-free access, same
User-Agent and 4-decimal obligations; the only cost is payload size. Rationale is
in the `MetNoRequest.path` doc comment, and `MetNoForecastRepositoryTests`
pins both the gust-present and gust-absent cases.

**Needs PO sign-off**: three PRD sections state `/compact` and should be
corrected to `/complete`, or the gust-based rule thresholds reworked. The code
implements the rule (gust is required), not the prose. Same disposition as the
AC2 station-id defect.

## GATE FW-3 was measuring a denominator nobody specified — three defects
Found 2026-08-11 when FW-3 failed at 40% on a suite that had just gone green.

**(a) Project discovery walked into the framework's own fixtures.**
`scripts/test-coverage.sh` resolved its scheme with a bare
`find . -name "*.xcodeproj" | head -1`, which returns
`.claude/gates/fixtures/HarnessApp/HarnessApp.xcodeproj` before the project's
own `.xcodeproj`. The gate then ran `xcodebuild -scheme HarnessApp` against
TideWindow.xcodeproj and FAILED for a reason with nothing to do with coverage.
Identical shape to the `security-scan.sh` defect that scanned an unrelated
DerivedData binary: a discovery step that reports on the framework instead of
the project. Fixed to prefer the repo root and to refuse to descend into
`.claude/`, `.build/`, `DerivedData/` and `worktrees/`.

**(b) Xcode 26 no longer writes a loose `.xccovreport`.**
Coverage now lives inside the `.xcresult` bundle. The gate looked only for
`*.xccovreport`, found none, and reported INCONCLUSIVE on a project with
coverage fully enabled and working. Honest, but wrong for every project on
Xcode 26. Fixed to fall back to the NEWEST `.xcresult` — sorted by mtime, not
`head -1` on an unsorted find, which would have graded last week's run.

**(c) The threshold was applied to the whole app target.**
PRD §4 (line 493) states the target precisely: "≥ 80% coverage on **Domain +
ViewModel**; scoring engine at 100% branch." The gate graded the whole app
target, which includes SwiftUI view bodies that unit tests never execute —
`AddSpotView.swift` alone is 1,017 uncovered regions, 27% of the entire
denominator on its own. The gate therefore produced a number the PRD never asked
for and that no amount of test-writing could move.

Added `COVERAGE_SCOPE`, a path regex. Unset = today's whole-target behaviour, so
no other project silently changes meaning. When set, BOTH figures print — the
whole-target number is never hidden, it just stops being the graded one. A scope
matching zero files exits 78 INCONCLUSIVE and never reads as 100%; verified with
a negative control before trusting the pass.

Measured after the fix: **91%** on Domain + ViewModel (696/762 lines), 40% whole
target. Registry FW-3 now carries the scope so `/go` grades the right thing
without an env var.

**Closed the gap the fix exposed.** With the correct denominator,
`ScoringUseCase` showed 93.79% (136/145) against §4's "scoring engine at 100%
branch" — four never-executed branches that a 40% overall figure had hidden:
the two one-sided height bands (`?? ±.greatestFiniteMagnitude` — a rule stating
only a ceiling, or only a floor), the `.night` arm of the light preference, and
the `return 0.0` arm where cloud AND light both fail. Now 145/145. The `.night`
one mattered most: `1 - daylight` inverted backwards would have recommended
every night window at noon, and nothing else in the suite would have caught it.

⚠️ Remaining: no gate checks the scoring engine separately from the Domain
aggregate, so this can regress to 93% while FW-3 still reports a green 91%.

**(d) The default test destination named a device that need not exist.**
`platform=iOS Simulator,name=iPhone 16 Pro,OS=latest` — on this host the newest
runtime is iOS 26.2, where "iPhone 16 Pro" is not installed (it exists only
against 18.0), so the destination matched nothing and xcodebuild dumped its
whole device list. Now auto-selected by UDID from the newest available iOS
runtime, because names are ambiguous across runtimes ("iPhone SE (3rd
generation)" exists on both 17.5 and 18.0 here).

## The rule the user picks in Add Spot step 3 was never persisted
Found 2026-08-11 while wiring F-003 — it had nothing to score against.

`AddSpotViewModel.selectedPresetKey` was set by the View, validated for step
advancement, and then dropped on the floor. `save()` wrote the spot and its
station and never mentioned the rule. There was no `RuleRepository`, no
`PersistedRule`, and `RulePreset` existed only inside `AddSpotView` as three
display strings (key/title/thresholds) with no thresholds behind them.

So the last step of onboarding — the one §0.5.2 says the product actually sells,
"the user's own encoded local knowledge" — collected a choice and discarded it.
Nothing failed. The spot saved, the sheet dismissed, the success haptic fired.
F-001's own tests passed, because they asserted the spot was saved and the
preset key was only ever checked for step advancement.

Fixed at the seam rather than papered over at the call site:
`Domain/UseCases/RulePresets.swift` (presetKey → real `WindowRule`),
`RuleRepository` + `SwiftDataRuleRepository` + mock, `PersistedRule` registered
in the schema, and `AddSpotViewModel.save()` now writes the rule with the spot.

⚠️ PRESET THRESHOLDS NEED PO SIGN-OFF. The PRD never states them. Where the
user-facing copy states a number, the code matches it exactly — a preset that
scores differently from its own description is the app lying about a decision
the user is making. Two values are INVENTED:

  - `deep_minus_tide` gust cutoff **25 kt**. The copy stated a comfort limit and
    no hard cutoff, but `gustCutoffKnots` must exceed comfort and R-2.2.2 makes
    it a hard `.skip` override — it cannot be left unset. The copy was amended
    to state it rather than let a threshold that forces `.skip` stay invisible.
  - `dawn_glass_off` stage phase **.highSlack**. "Glass-off" names a wind and
    light condition, not a tide stage, and the copy states no phase — but every
    rule must choose one, because R-2.1.1 derives candidate spans from it. This
    is the preset most in need of confirmation.

## R-2.4.1's deadline would not have fired under an injected clock
Found 2026-08-11 in my own first draft of `WindowsViewModel.fanOut`, before it
was tested.

The first version precomputed `deadline = clock.now + fanOutBudget` and checked
`clock.now >= deadline` inside the `for await` loop. That reads correctly and is
wrong twice over:

  - `AppClock` is INJECTED, and every test uses `FixedClock`. A fixed clock never
    advances, so the branch is dead in exactly the tests meant to prove the
    deadline works. It would have been a green suite over an unenforced bound.
  - In production the check only runs when a child task completes. If every
    child is stalled on a slow network — the case R-2.4.1 exists for — no event
    arrives, the loop never re-evaluates, and the fan-out waits forever.

Replaced with a racing task that sleeps for the budget and returns
`.deadlineReached`, ending the group. `withTaskGroup` cancels the outstanding
children when the body returns, which is what makes "cancel outstanding tasks"
true rather than a comment. Pinned by a test with a 0.15 s budget against a
5 s forecast stall.

The general shape is worth remembering: **an injected clock makes wall-clock
comparisons untestable, and a timeout that is only checked on someone else's
completion is not a timeout.**

## Five Windows-screen defects that only a rendered pixel could find
Found 2026-08-11, F-003 STEP 4. Every one of them passed FW-4, FW-8, FW-10,
FW-11 and FW-12, and the test suite was green throughout.

1. **`-screen Windows` rendered UNKNOWN SCREEN, and the capture reported
   success.** The identifier is case-sensitive (`windows`). `ui-visual-capture.sh`
   checked render DISTINCTNESS — "4 of 4 differ" — and exited 0. Four distinct
   photographs of an error page are still four distinct photographs. The v26.1
   F-02 fix made the app refuse to fall through to a default screen, which is
   why this was catchable at all; the remaining gap is that the script has the
   valid identifier list and does not compare `$SCREEN` against it before
   launching. Cheap fix, real saving.

2. **`.windows` resolved to the Phase 3 scaffold placeholder.** `RootView`'s
   `destination(for:)` only handled `.addSpot`; everything else fell to the
   placeholder. So the real screen was the tab root, and a pushed `.windows`
   route covered it — a screen titled "Windows" with a "Windows" back button
   and "Phase 3 scaffold" as its body. Fixed by resolving `.windows` to the same
   builder the tab root uses, and by making `AppRouter.go(to:)` treat a TAB ROOT
   as pop-to-root rather than a push, so a deep link to a tab lands on the tab
   instead of stacking a duplicate of it.

3. **The capture fixture could not show the property being graded.** The first
   `-screen` fixture gave all four spots the same rule and the same station, so
   every window scored identically and every score track rendered full-width.
   This screen's entire composition is "two rows compare by length on a shared
   track" (design-vocabulary, from the Windows/A render) — and FW-16 would have
   passed on a render with nothing to compare. Fixed by giving each fixture spot
   a different rule, so the spread comes out of the real scoring path.
   General lesson: **a fixture that cannot fail the thing being verified is the
   same defect class as a gate that cannot fail.**

4. **`.background()` painted a grey band floating in a white screen.** Applied to
   `content` alone, it only covered the empty state's intrinsic size. The empty
   state also floated to vertical centre, against the vocabulary's explicit
   "sparse content stays top-aligned". Every colour token was correct, so FW-11
   had nothing to say.

5. **Three competing accent masses** — see the FW-13 entry below.

## FW-13 returned false on the Windows screen, and it was right
Found 2026-08-11 by applying the rubric to the render.

`ux-behavior.md` §15.4 says the top row is dominant "because it is the ONLY row
whose score bar is filled in `colorAccent`". The implementation filled accent for
every `.go` row, which put three amber tracks on one screen. Each was legal under
the single-hue rule; together they spent the emphasis the "decision in under 10
seconds" target depends on, and the vocabulary's single-emphasis rule forbids it
independently. Accent is now position-1 only; a second `.go` keeps `.headline`
Semibold and its own track length.

Worth recording because FW-13 was **manual self-attestation until v26** — the
model asserting it had checked. This is the first time in this project it has
returned false, and the finding was invisible to every mechanical gate.

⚠️ PROCESS DISCLOSURE, same as Phase 3.5: FW-13 and FW-14 are `type: prompt`
gates. `gate-run.sh` reports them INCONCLUSIVE by design — a shell runner cannot
decide them. This session operates under a standing instruction not to invoke
subagents unless asked, so both rubrics were applied by the main loop reading
the rendered PNGs, and the verdicts are recorded in
`.claude/visual/windows/MANIFEST.md`. The pixel-based basis was obtained; the
reviewer's INDEPENDENCE was not. To get that, dispatch `@ui-reviewer` against
`.claude/visual/windows/` with the two rubrics.

## AX5 truncated the END of every tide window
Found 2026-08-11 in the light-ax5 render. This is the one that would have
shipped.

At Dynamic Type AX5 the row header's `HStack` compressed the time range to
`09:42–…`. A window IS a span — start and end — so AX5 users saw half of the
answer, on the screen whose entire job is the answer. The spot name truncated
too, but a name is recoverable from context and an end time is not.

UX-6's ACCESSIBILITY_XXL row and §19 both require "no truncated text". Nothing
mechanical caught it: the layout is correct at every non-accessibility size, and
`lineLimit(1)` on a time range is ordinarily right.

Fixed with `AnyLayout` — `HStackLayout` at normal sizes, `VStackLayout` at
accessibility sizes — so the row keeps its identity across the switch and a
Dynamic Type change re-lays-out rather than tearing down and re-animating every
row. Verified against both AX5 renders after the fix.

## AC11 (deep link to a window) is BLOCKED on window persistence
Found 2026-08-11, F-003 STEP 5.

`tidewindow://window/{uuid}` names a WINDOW. `.spotDetail(spotId:focusWindow:)`
needs the SPOT that owns it. `DeepLink.resolve` is pure and synchronous by
design — it cannot do that lookup — and the original code papered over it:

    return gate(.spotDetail(spotId: id, focusWindow: id), hasCompletedOnboarding)
    // "The owning spot is resolved by the router, which has the store"

Nothing resolved it. The WINDOW's UUID sat in the `spotId` slot, so Spot Detail
would have fetched a spot by a window id and found nothing — a dead deep link
from the widget and the Live Activity, on cold launch, where it is only
observable in production.

**Worse: the test PINNED THE DEFECT.** `DeepLinkTests.windowLink()` asserted
`resolved == .spotDetail(spotId: id, focusWindow: id)` — the same wrong
assumption as the code, written by the same author in the same session. A test
that encodes the code's mistake is not evidence; it actively defends the bug.
That is the most expensive kind of green.

Fixed as far as it can be today: `Resolution` gained
`.needsWindowLookup(windowId:ifMissing:)`, so the type can SAY "unresolved"
instead of being forced to lie. RootView logs and falls back to the ranked list.

**Still blocked.** Real resolution needs windows to be PERSISTED — today they
are derived in memory on every refresh and there is no `PersistedTideWindow`.
Same dependency blocks AC11's second half ("if the window has expired, open Spot
Detail scrolled to the next window with 'That window has passed'"). Both land
with window persistence in Phase 5 / F-005, not before.

## The outcome prompt was unusable at AX5 — three defects on one sheet
Found 2026-08-11 in the outcomePrompt AX5 render.

1. The title "How was it?" — the screen's entire question — was pushed off the
   top of the medium detent by a fixed `VStack`.
2. Every option truncated: "Better than sc…", "About as scor…", "Worse than s…".
   On a four-option question, the user could not read the options.
3. "Skip" was clipped off the bottom, so the decline affordance on an OPTIONAL
   prompt was unreachable for exactly the users most likely to want it.

Fixed with a `ScrollView`, wrapping labels, and `.medium`/`.large` both offered.

Also worth recording: a revision of this fix auto-selected `.large` at
accessibility sizes from `.onAppear`, and the AX5 render showed it plainly still
at medium. The auto-selection was REMOVED rather than left with a comment
describing behaviour the pixels contradict. The `ScrollView` is what actually
guarantees reachability, and that is visible in the render.

Second screen in a row where AX5 was the render that mattered. Light/dark
default caught nothing on either; AX5 caught five defects across the two.

## FW-16 DESTROYED ITS OWN EVIDENCE AND REPORTED PASS — three defects
Found 2026-08-12, F-003 STEP 6. This one invalidated my own earlier claims, so
it is written down plainly.

**(a) `gate-run.sh` never read the registry's `verify` field.**
FW-16's entry has carried `"verify": "... --verify $SCREEN"` since v26.2.
`grep -n verify scripts/gate-run.sh` returned NOTHING. The runner only ever ran
`check`, which is a capture, and a capture exits 0 whether or not a human has
opened a single PNG. That is precisely the P1-4 defect the registry's own
`v26_2_note` says was fixed: "an unread capture and a read one were
indistinguishable to every caller". The field was added; the reader never was.

**(b) The capture OVERWROTE a completed MANIFEST.md in silence.**
Because `check` was a full re-capture, running the gate regenerated the blank
template over the verdict table — and the verdict table IS the gate. So the
sequence "capture → read four PNGs → write verdicts → --verify passes → run the
phase sweep" ended with the verdicts deleted by the sweep that reported them
passing.

**Consequence, stated honestly: commits `dee708d` and `bb88d8e` say "FW-16
PASSED" and contain a BLANK manifest.** The renders were genuinely read and the
verdicts genuinely written — the git history shows the template, because the
phase sweep between writing and committing erased them. The claim was true when
made and false in the artifact, which is the worst combination and exactly what
this framework's INVARIANT is aimed at.

**(c) The gate could not be run twice without destroying its own evidence.**
Even with (a) and (b) fixed, `check` re-capturing means the second run supersedes
the verdict the first run just verified.

Three fixes, each negative-controlled before being trusted:

1. `gate-run.sh` now reads `verify` and takes ITS exit code. `check` still runs
   (it produces the artifact) but no longer decides anything. A `check` that
   exits 78 short-circuits — there is nothing to verify.
2. A capture that would overwrite a COMPLETED verdict copies it to
   `MANIFEST.superseded.md` first and says so loudly. New pixels still demand a
   new read — the template is still written — but nothing is lost silently.
3. FW-16's `check` is now `--ensure <Screen>`, which **never captures and never
   writes**. It answers one question: is there a read-and-judged capture for this
   screen? A gate that silently produced the artifact it grades would be marking
   its own homework.

`--ensure` distinguishes the two non-pass outcomes, which the registry's
`_outcomes` contract requires and which conflating would hide an unread capture
in the same bucket as a machine with no simulator:

    nothing ever captured  -> 78 INCONCLUSIVE (no artifact; the gate cannot run)
    captured but unread    -> hands off to --verify, which exits 1 FAIL

Verified all three paths after the fix: completed verdict PASS, unticked verdict
FAIL, never-captured INCONCLUSIVE — and the completed manifest now survives a
full `gate-run.sh --phase 4` sweep intact.

## AC11 is UNBLOCKED — window persistence landed
Resolves the AC11 entry above.

`PersistedTideWindow` + `WindowRepository` (protocol, SwiftData impl, mock).
The subtle part is that `upsert` matches on the **derived identity** — spot plus
start plus end, rounded to whole seconds — and NOT on the UUID. R-2.1.1
re-derives windows from the tide extremes on every refresh and mints a fresh
UUID each time, so matching on id would insert a duplicate row per refresh and
orphan everything holding the old one: the deep link, the running Live Activity,
the `WindowOutcome`.

Two behaviours fall out of that and are the reason the seam is worth its weight:

  - **A refresh no longer disarms an armed window.** Scoring always produces
    `.scored`; the stored STATUS wins, so the user's commitment survives a
    background refresh instead of being silently reset while its Live Activity
    keeps counting down on the Lock Screen.
  - **A window that stops deriving is deleted if uncommitted, VOIDED if armed
    or running** — §9.2 says an armed window whose predictions were invalidated
    becomes `voided` and surfaces `AppError.dataInvalidated`, not vanishes.

Tested twice over: `WindowPersistenceTests` against the mock, and
`SwiftDataWindowRepositoryTests` against the REAL repository on an in-memory
container. The mock reimplements the identity rule rather than wrapping it, so
testing only the mock would prove the test double behaves — which is not the
thing that ships. Both are asked the same questions, including sub-second
derivation drift.

## AC12 RTL is VERIFIED — and the design is why nothing broke
Closed 2026-08-12 with a real render, not an assertion.

`ui-visual-capture.sh` has no RTL axis, so the capture was taken directly with
`-AppleTextDirection YES -NSForceRightToLeftWritingDirection YES`. Evidence:
`.claude/visual/windows-rtl/light-rtl.png` + its MANIFEST.

All four AC12 clauses pass with NO code change:
  · the score bar fills right-to-left (SwiftUI mirrors `ZStack(alignment:
    .leading)`, so the encoding survives the flip)
  · spot name and verdict lead from the right; the time range moves left
  · the bearing is TEXT ("gust 9 kt from NW"), never a glyph
  · monospaced times stay left-to-right inside a right-to-left row

Worth recording WHY it passed rather than just that it did: the two things that
usually break under RTL are a directional glyph and a hard-coded
`.leading`/`.trailing` pair. AC12 itself forbids the first — and an unmirrored
arrow under RTL points at the OPPOSITE compass bearing, which is a wrong answer,
not a layout artefact. Building the compass as text
(`WindowsViewModel.compass`) meant there was nothing to get wrong.

NOT covered: Arabic STRINGS (no `ar` localization exists yet — Phase 6), and
RTL at AX5. The LTR AX5 renders drove the `AnyLayout` fix; the RTL × AX5
combination has not been seen.

Framework gap left open deliberately: adding a 5th render to the capture matrix
would disturb `--verify`'s "4 of 4" distinctness contract and its 7-verdict
count. An opt-in `--rtl` mode writing to `.claude/visual/<Screen>-rtl/` is the
right shape when a second screen needs it; one screen did not justify the risk
late in a long run.

## The ContextSlice advisory was crying wolf — 119 phantom "[REMOVED]" flags
Found 2026-08-12. Present since the very first session (visible as deleted
`prev/*.section` files in the opening `git status`) and ignored for days, which
is the whole problem with alert fatigue.

`.claude/context/.prd-snapshot/` is a DERIVED LOCAL CACHE:
`scripts/lib/prd-slice-diff.sh` splits the PRD into per-section files and rolls
`cur/ → prev/` on every PRD touch. **It was tracked in git** — 30 files.

Two consequences:
  · every roll churned 30 tracked files, so `git add -A` committed whatever
    transient state happened to exist
  · a checkout could restore a STALE `prev/`, after which the next diff reported
    EVERY section as "[REMOVED]" — 30 at a time, and the unverified ledger grew
    to 119 entries

The advisory is meant to say "regenerate exactly this slice". Saying it about
all 30 sections, session after session, means the one time it is right nobody
reads it. It also produced actively WRONG guidance — "Section 14 → nfr-security"
— the separate defect already logged above.

Fixed by untracking it and adding it to `.gitignore`, exactly like DerivedData:
the diff is only meaningful against the previous state of THIS working copy.

Verified after the fix, including a negative control: first run rebuilds the
baseline silently, second run says "no section content changed", and a real
one-line edit to §8 was reported as exactly **1 section affected** — not 30.

## I wrote a test that could not fail, and caught it before committing
Found 2026-08-12, F-004 STEP 1-2. Recorded because it is the exact defect this
project keeps finding in the framework, produced by me.

R-3.2.1 permits exactly ONE notification category, and §7.2 calls a second one a
P0 defect. My first attempt to pin that was:

    let permitted = Set(["requestAuthorization", "isAuthorized",
                         "scheduleLeadOnly", "cancelLead", "pendingRequestCount"])
    #expect(permitted.filter { $0.hasPrefix("schedule") } == ["scheduleLeadOnly"])

That compares a literal I wrote to itself. Widening the protocol could never
make it fail — it was decoration with an assertion's syntax, and it would have
sat there looking like coverage of a P0 guardrail.

Replaced with a test that reads the PROTOCOL DECLARATION out of
`RepositoryProtocols.swift` (located relative to `#filePath`, so it does not
depend on the runner's working directory) and counts `func schedule…`
requirements.

**Negative-controlled twice**, because the first control was invalid: adding a
bare requirement broke every conformer, so the suite failed to COMPILE and the
test never ran — a compile error is not evidence the test detects anything.
Re-run with a default implementation in an extension so everything still
compiled: the test then failed with `(schedulingFuncs.count → 2) == 1`, which is
the real thing being detected.

Lesson worth keeping: **a negative control that breaks the build proves nothing
about the assertion.** Make the injected defect compile.

## An ORDERING acceptance criterion needs an INTERLEAVED log, not two arrays
Found 2026-08-12, F-004 STEP 3. Second time this session I wrote a test whose
own comment overclaimed what it verified — worth a pattern entry rather than
another one-off note.

E03-F01 AC4: "on confirm A's Activity is ended `.immediate` **before** B's is
requested, so at no instant do two Activities exist."

The first mock recorded two separate logs, `started` and `ended`, and the test
asserted on both plus the final running set. Every one of those assertions
passes for the WRONG order too:

    correct:  end(A) → start(B)   ended=[A]  started=[B]  running=[B]
    wrong:    start(B) → end(A)   ended=[A]  started=[B]  running=[B]

Identical. The defect the AC exists to prevent — two countdowns on the Lock
Screen at the same instant — lives entirely in the interval between the two
calls, and two separate arrays cannot represent an interval.

Fixed by giving the mock ONE interleaved `events: [Event]` log and asserting the
exact sequence. Negative-controlled by inverting the ViewModel to start B before
ending A: the test fails on the sequence comparison, and every other assertion
in the same test still passes — which is the clearest possible demonstration
that the other assertions were never covering this.

**General rule worth carrying:** if an AC says "before", "then", or "at no
instant", a test that inspects only END STATE cannot verify it. Record the
sequence.

## "BUILD SUCCEEDED" on an app that cannot be INSTALLED
Found 2026-08-12, F-004 STEP 4, adding the widget extension.

My first `TideWindowWidget/Info.plist` omitted `CFBundleExecutable` and
`CFBundlePackageType`. The extension compiled, the app compiled, the extension
embedded, and `xcodebuild build` printed **BUILD SUCCEEDED**. Then:

    App installation failed: Unable to Install "TideWindow"
    Bundle .../PlugIns/TideWindowWidget.appex has missing or invalid
    CFBundleExecutable in its Info.plist

The whole APP is refused because of one key in an EXTENSION's plist. Nothing in
the compile stage looks at it.

Two things worth keeping:

1. **A green build says nothing about installability.** The Phase 4 gate set is
   compile-and-test shaped; what caught this was the UI test trying to launch
   the app, and `gate-run.sh --phase 4` reporting FW-3 FAIL for a reason that
   had nothing to do with coverage. Had the suite been unit-tests-only, this
   would have shipped to the first device run.
2. It is the same shape as the `.appex` bundle-id and the missing
   `NSSupportsLiveActivities`: extension configuration fails at INSTALL or
   RUNTIME, never at compile. The remaining ones on this feature — the App
   Group, the entitlement — will land the same way.

Fixed with both keys set from build settings (`$(EXECUTABLE_NAME)`,
`$(PRODUCT_BUNDLE_PACKAGE_TYPE)`) rather than literals.

## I hardcoded two values into the Live Activity and caught it before commit
Found 2026-08-12, F-004 STEP 4.

`LiveActivityCoordinator.start(...)` took only `windowId`, `spotName` and the
computed `ActivityWindow`, so building `TideWindowActivityAttributes` I filled
the two remaining fields with literals:

    scoreAtArm: 0,
    datum: "MLLW"

Both are wrong in a way no test would have caught, because no test looked:

  · `scoreAtArm: 0` — §22 and R-3.1.1 both rely on the score being FROZEN at arm
    time. Zero is not frozen, it is absent, and the Lock Screen would have shown
    a window the user armed at 82 as a 0.
  · `datum: "MLLW"` — R-1.2.2 says the datum comes from the STATION, and Great
    Lakes stations publish **LWD**. AP-05 treats a numeral without correct
    provenance as worse than no numeral. The Live Activity displays a height, so
    the rule applies there too — a hardcoded datum puts a WRONG datum next to a
    RIGHT height.

Fixed by widening the protocol to carry both, plumbing `scoreAtArm` from the
window and `datum` from the station via `StationIndex` (the same pattern the
Windows ledger already uses for the station time zone), and asserting both in
`armDoesAllThree`.

Pattern: **a placeholder that compiles is more dangerous than one that does
not.** Both of these were plausible-looking constants in a struct literal, and
the process boundary meant no existing test could see them.

## Every screen this session has needed an AnyLayout H→V at accessibility sizes
Pattern entry, after the third occurrence. 2026-08-12.

  · Windows ledger — the time range truncated to "09:42–…", deleting the END of
    every window. A window IS a span.
  · Outcome prompt — every option truncated ("Better than sc…") on a
    four-option question, plus the title pushed off the top and Skip clipped.
  · Spot Detail — the readouts truncated to "… m…" and "… sc…", deleting the
    height and the score, which are the two numbers that screen exists to show.

Three different screens, three different `HStack`s, same failure: a horizontal
row of two-to-three text columns is correct at every non-accessibility size and
destroys content at AX5. `lineLimit(1)` on a value is ordinarily right and is
exactly what does the damage.

The fix each time was the same shape:

    let layout = dynamicTypeSize.isAccessibilitySize
        ? AnyLayout(VStackLayout(alignment: .leading, spacing: …))
        : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: …))

`AnyLayout` rather than two branches returning different trees, so the row keeps
its identity across the switch and a Dynamic Type change re-lays-out instead of
tearing down.

**No mechanical gate catches this.** FW-11 checks tokens, FW-12 checks tap
targets, FW-10 checks copy — every one of them passed on all three screens. Only
the AX5 render caught it, every time. UX-6's ACCESSIBILITY_XXL row is the
requirement; FW-16's AX5 capture is the only thing that enforces it.

Worth doing at Phase 6: sweep every remaining `HStack` that pairs a value with a
unit or a label and apply the switch pre-emptively, rather than finding each one
a render at a time.

## Opacity was the wrong lever — three renders to find it
2026-08-12, Spot Detail (the Signature Moment).

The vocabulary's binding test for this screen is "the Window Band must be the
brightest element present", and it separately records that the prototype
rendered "the band and the Arm CTA as two competing amber masses".

I tried to satisfy the binding test by raising the band's fill opacity:
0.30 → 0.55 → 0.85. Each step was defensible reasoning toward the stated goal.
The third made it **worse in the precise way the vocabulary warned about**: at
0.85 the band and the accent-filled CTA became the same solid amber — two
competing masses, exactly the recorded failure.

The lever was the HUE, not the opacity. The Arm CTA is now filled in
`colorPrimary`; the accent belongs to the band alone on this screen. Filled, so
UX-3 still holds. Recorded as DV-04.

**Generalisable:** when a target is stated as a comparison ("X must be brighter
than everything else"), pushing X is only one of two moves, and pushing X can
converge on the failure state. The render is what distinguished them — the
reasoning at each step read as sound.

## `AppMotion.respecting` does not stop a scale — it only changes its curve
Found 2026-08-13, F-004 STEP 6, while implementing AC7. App-wide.

`PrimaryButtonStyle` and `SecondaryButtonStyle` both did:

    .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
    .animation(AppMotion.respecting(AppMotion.buttonPress, reduceMotion: reduceMotion),
               value: configuration.isPressed)

That LOOKS like it honours reduce motion, and it is exactly the pattern
`swift-patterns.md` Pattern 7 prescribes. But `respecting` returns an
`easeInOut(duration: AppDuration.fast)` when reduce motion is on — it swaps the
CURVE. The `scaleEffect` value still changes from 1.0 to 0.98, so **the button
still moves**; it just eases differently.

E03-F01 AC7 is explicit: "no bounce or scale animation occurs anywhere in the
arm flow". A user who asked for no motion was getting motion on every button in
the app, and the code read as compliant.

Fixed at the styles, not at the call site, because it is wrong everywhere:

    .scaleEffect(reduceMotion ? 1.0 : (configuration.isPressed ? 0.98 : 1.0))

**Same shape as DV-03** (the score track, where `respecting`'s substitute
animation contradicted §14's named fallback for `verdictReveal`). The general
lesson is worth stating once: *`respecting` decides HOW something animates, never
WHETHER it animates.* Any AC phrased as "no X occurs" needs the VALUE gated, not
the animation.

Worth a Phase 6 sweep: every `scaleEffect`/`offset`/`rotationEffect` whose only
reduce-motion handling is `AppMotion.respecting`.

## A guard that could not fire: `armedWindow()` never returns a voided window
Found 2026-08-13, F-004 STEP 6, before it was tested.

AC9 requires that when a rule edit voids the armed window, the app disarms it,
ends the Activity and tells the user. My first implementation:

    guard let armed = try? await windows.armedWindow(),
          armed.status == .voided else { return }

`WindowRepository.armedWindow()` filters to `.armed` / `.running` **by
definition**. A `.voided` window is precisely the one it can never return, so
the guard was unreachable and `disarmIfInvalidated()` was a no-op that compiled,
read correctly, and did nothing.

Fixed by looking the window up by the id the view model actually armed, which is
state it already holds. Negative-controlled: restoring the `armedWindow()`
version fails four assertions in "A voided armed window is disarmed and the user
is told", and a dedicated test now pins the trap explicitly — it asserts that
`armedWindow()` returns nil in that state AND that the invalidation is still
detected.

Pattern: **a query whose filter excludes the state you are testing for is a
guard that cannot fire.** Reading `armedWindow()` as "the window that was armed"
rather than "windows currently in an armed state" is what made it look right.

## E03-F01 AC12 needs a real Lock Screen — recorded as a MANUAL GATE
2026-08-13. F-004 cannot be marked DONE without it.

AC12 requires the Live Activity to mirror under RTL: the Lock Screen
presentation swaps leading/trailing, the countdown uses the system's bidi and
locale numerals, the Window Band fills right-to-left, and the compact Dynamic
Island pair swaps sides.

None of that is reachable from `ui-visual-capture.sh`. The Activity renders in
the SYSTEM's process on a real Lock Screen or in the Dynamic Island — not inside
the app, so `-screen <name>` cannot navigate to it and `simctl io screenshot`
cannot photograph it. This is a different limitation from the app-side RTL check
done for E02-F02 AC12, which WAS captured by forcing
`-AppleTextDirection YES` on the app process.

Options, in order of cost:
  1. Xcode's Live Activity preview canvas (`#Preview(as: .content, using:)`)
     with the RTL environment — a human reads it in Xcode.
  2. A physical device with the system language set to Arabic.

Recorded rather than claimed. Everything in the presentation that CAN be
reasoned about statically was: the countdown is `Text(timerInterval:)` so the
system owns bidi; the bearing is TEXT not an arrow glyph; the band uses a
leading-aligned ZStack that SwiftUI mirrors. But none of that is evidence, and
the whole point of FW-16 is that reasoning about a layout is not seeing it.

## Overpass is the third API and the easiest to abuse by accident
2026-08-13, F-005 STEP 1-2. Worth stating beside the other two.

  · CO-OPS asks clients to space out load. Behavioural; enforced by a 250 ms
    spacer actor.
  · MET Norway REFUSES non-compliant requests with 403. Enforced by headers and
    4-dp coordinates; a violation is loud and immediate.
  · Overpass is VOLUNTEER-RUN and sheds load by QUEUING, not refusing. It will
    not usually tell us we are wrong — it will get slower, for everyone.

That last property makes the failure mode invisible from inside the app, which
is why the discipline had to go somewhere observable:

  · `out center`, never full geometry — a slipway drawn as a way has dozens of
    nodes and the app renders ONE pin.
  · A server-side `[timeout:25]` so Overpass can kill a runaway query rather
    than us abandoning a long one.
  · A 30 s client timeout, deliberately longer than the 4 s the other two get:
    this is never on the critical path (ERR-OSM-001 degrades one section), and a
    4 s timeout against a queuing instance would fail constantly and RETRY
    constantly, which is precisely the load the policy asks us not to create.
  · A 60 s backoff (AC3) armed by 429/504 **and** by the HTTP-200-with-a-remark
    path — the same rate limit wearing a different hat.

The 200-with-remark trap is the same shape as CO-OPS's HTTP-200-with-an-error-
body: reading the status code alone turns AC3's ERROR state into AC1's EMPTY
state, and tells the user "OpenStreetMap has nothing tagged near here" when the
truth is "we were rate limited". That is a lie about the map, not a cosmetic
mistake. My first implementation threw for it WITHOUT arming the backoff, so the
app would have retried a load-shed instance immediately and forever.

`StubURLProtocol` was written to make the backoff testable at all — the first
version of that test asserted `rateLimitBackoff == 60`, which is true whether or
not the backoff functions. Negative-controlled: removing the arming fails both
tests, including the assertion that the second call issues NO request.

## My own `rm -rf` defeats the MANIFEST preservation I built
2026-08-13, F-005 STEP 3-4. Process, not code.

v26.7 added: a capture that would overwrite a COMPLETED verdict copies it to
`MANIFEST.superseded.md` first, so nothing is lost silently. It works — it fired
correctly earlier in this session.

Then I ran `rm -rf .claude/visual/spotDetail && ui-visual-capture.sh …` out of
habit, which deletes the manifest BEFORE the capture can preserve it. The safety
net had nothing to catch. The prior verdict survived only because it had been
committed (6367bf1).

The `rm -rf` was never necessary: the capture overwrites the PNGs anyway and now
handles the manifest correctly. Dropping it.

Worth recording because it is the same shape as the gate defects logged above,
with me as the cause: **a safety mechanism only helps if the workflow around it
does not route past it.**

## AC5 attribution is below the fold in every spotDetail capture
2026-08-13. Recorded so it is not mistaken for verified.

E01-F02 AC5 requires "© OpenStreetMap contributors, ODbL" to render as a
`.caption2` footer in the loaded, empty AND error states. The fixture supplies
four access points, which pushes that line past the bottom of all four renders.

Established: the line sits OUTSIDE the state switch in `AccessPointSection`, so
it cannot be skipped by a state; and `AccessPointsViewModelTests` asserts every
loaded point carries the attribution string.

Not established: that it is on screen. A structural argument plus a data-level
test is not a render, and this project's whole FW-16 premise is that the two are
different facts.

Close it with a scrolled capture, or one with the section in its empty state —
Phase 6, alongside the RTL sweep and the `AnyLayout` sweep.

## F-007 · App Group unreachable on unsigned builds (2026-08-14)

`CODE_SIGNING_ALLOWED: NO` means the binary carries no entitlements, so the
`group.com.CuongDD.TideWindow` container does not resolve and the SwiftData
store falls back to the app-private path. Confirmed with `codesign -d`
("code object is not signed at all") and by finding no `TideWindow.store`
under `Shared/AppGroup/`.

Consequence: the widget renders its empty state on any locally-built simulator
install. E03-F02's AC1–AC5 are verified by unit tests and the `-screen widget`
fixture; the end-to-end "app writes → widget reads" path is INCONCLUSIVE.

Resolved by Phase 9's signing work, which project.yml already schedules. Until
then, do not read an empty widget on a dev build as a widget bug.

## F-009 · StoreKit paths unexercised (2026-08-14)

`StoreKitPurchaseService` has never run: `Product.products(for:)` returns
nothing without App Store Connect products or a `.storekit` configuration.
The unverified-transaction rejection and `revocationDate` refund check are
implemented and UNTESTED. Everything above them (AC1–AC6) is tested through
`MockPurchaseService`.

Not a blocker for other work — `EntitlementService` is the seam and the mock
satisfies it. Blocks any claim that purchasing works.

## Phase 5 · Six PRD screens were never built (2026-08-14)

PRD §12.2 lists 14 screens; 6 have no view and no view model: Spots (Tab 2),
Station Picker, Onboarding, Settings (Tab 3), Data Sources, Provenance. Three
belong to F-001 (E01-F01), which had been marked NEEDS_VERIFICATION — only Add
Spot was ever built. The other three appear in §12.2 with no feature ID owning
them, so no Phase 4 task would have produced them.

There is also no TabView; §12.2 specifies three tabs.

Found by TASK_5.1's navigation audit, mechanically: `AppRouteCoverageTests`
parses `destination(for:)` for the routes it really handles, and a per-row
grep for each §12.2 ViewModel name. docs/audits/navigation-graph.md
