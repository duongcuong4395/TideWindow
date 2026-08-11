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
