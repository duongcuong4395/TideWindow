# CHECKPOINT — Session State
> LAST_UPDATED: 2026-08-14 09:45:00

## CURRENT_POSITION
PHASE: 6 | TASK_ID: 6.7 | TASK_NAME: visual-verification-sweep | STATUS: ✅ DONE

## TASK_6.7
14 screens PASS FW-16, baselines set for all 14. accessPoints is recorded
FIX REQUIRED rather than passed: it renders the DEBUG scaffold, exactly as
`unresolvedRoutes` declares, and passing a placeholder is the failure FW-16
exists to prevent.

ADD SPOT, AX5: the MAP collapsed to zero height and disappeared — step 1's
entire interaction, on a screen whose instruction is "tap the map". Sized
`maxHeight: .infinity`, so expanded text left nothing over. Floor + scrolling
fixed it; that exposed the pinned CTA having no background, with text rendering
through "Next".

NEXT: 6.8 aesthetic verdict (FW-18, @ui-reviewer) — the first gate a screen can
FAIL for being generic.

## TASK_6.5
Nothing to fix — the motion posture was already correct. Sheets and pushes use
system transitions BY DESIGN (UX-4 forbids overriding them); the five unstyled
buttons are system controls in List rows where iOS supplies the press feedback.

Rejected the spec's "Success → scale bounce" for the fourth time this phase
(AP-04). The valuable output was making the distinction enforceable: four
`.success` haptics all fire on WRITES; arming uses `impact(.medium)` because it
completes nothing. Negative-controlled.

## TASK_6.4 — the string audit found UI defects, not just copy defects
1. NO WAY TO DISARM. `spot_detail.disarm` was an orphaned key;
   `ArmWindowViewModel.disarm()` had existed and been tested since F-004 with
   NO caller. The Arm button said "Arm Window" even when armed.
2. The armed-window glyph was `.accessibilityHidden(true)` — the only cue
   distinguishing an armed row, invisible to VoiceOver.
3. `ScaffoldPlaceholder` shipped "Phase 3 scaffold — screen not built yet" in
   RELEASE. Now DEBUG-only, with real copy for users.
4. The Live Activity's hardcoded English moved into the shared catalogue.
5. `LocalizationTests` asserted a key family the app never rendered — it passed
   because the keys RESOLVED, not because any screen showed them.

## TASK_6.3
FW-6 PASS. H-04 fully satisfied — every animation respects Reduce Motion, the
three direct `withAnimation` calls each explicitly guarded.

RTL SWEEP DONE (deferred since F-004). `-AppleLanguages '(ar)'` alone does NOT
mirror — the app has only English strings so iOS keeps LTR. Forced with
`-AppleTextDirection YES -NSForceRightToLeftWritingDirection YES`.
F-008 AC6 verified: layout mirrors, compass does NOT (W stays left).

§5.4 GAP FOUND AND FIXED: the bracketing extremes were bare DOTS, not labelled
with their published times and heights. Now labelled, in the station's zone.
DV-05 records that the tide curve deliberately does not mirror under RTL.

STILL OPEN: F-004 AC12 (Live Activity RTL) and F-007 AC6 (widget RTL) — both
render in a system host, not in the app, so forcing the writing direction on the
app process does not reach them.

## TASK_6.2
All 12 semantic tokens already had dark variants. The defect was `AccentColor`,
which shipped EMPTY — so the tab bar, every Link, the back chevron and the `+`
rendered in iOS blue, a colour absent from the palette, while design-system.md
assigns "NavigationBar tint, links" to colorPrimary. Survived twelve screens of
visual verification because system blue on system chrome looks like a decision.
Now populated and tested; negative-controlled.

## TASK_6.1
Technical sweep found nothing: zero Color literals, zero hardcoded durations,
zero AnyView, zero ObservableObject, zero oversized bodies (measured by
brace-matching, not file length). FW-11 PASS.

The real deliverable was AP-05's `MeasurementText`, which the design direction
has required since Phase 2.5 and which did not exist. Built, Spot Detail
migrated, six tests. The score deliberately stays out of it — derived and
dimensionless, it has no provenance to carry.

GATE 8 exception honoured: TideCurveCanvas and WindowBandShape left single-use.

## TASK_5.4 result
ThreadSanitizer: 394 tests, ZERO data races. All repositories are actors, all
`@Observable` view models are `@MainActor`, no stored mutable global state.
Two `@unchecked Sendable` (both lock-protected, one test-only) reviewed rather
than accepted; `MutableClock` is now hammered by 100 concurrent tasks so the
annotation is checked.

One real warning fixed: `ThresholdStepper` handed its stored closure to
`Binding(get:set:)`, which wants `@isolated(any) @Sendable`. Annotating the
property `@MainActor` CRASHES the Swift frontend (report_size_overflow) on this
toolchain, so the setter is a closure literal formed inside the main-actor body.

AC1's 100 ms budget measured for the first time (~0.5 ms/pass). R-2.4.1's
6 s fan-out promoted from a bare default parameter to a named constant.

## TASK_5.3 — three findings
1. `scenePhase` observed NOWHERE in the app.
2. `reconcileOnLaunch()` never ran at launch — only from Spot Detail's `.task`,
   so a force-quit with a window armed left an orphaned Live Activity counting
   down until the user happened to open that spot.
3. R-2.5.2's verdict re-cap fired at 3 h instead of 12 h — nine hours of
   under-reporting — AND an existing test asserted the wrong behaviour, passing
   because the code did the same wrong thing.

Universal links deliberately NOT added: they need a domain this project does not
operate, and the entitlement without the server half is a capability that
silently never fires. Cold start lands on Windows by design (§17.1).

## TASK_5.2 findings — three second-sources-of-truth, all user-visible
1. ENTITLEMENT held in SEVEN places, each caching `EntitlementService.current()`
   in its own view model. `RuleEditorViewModel.load()` guards on
   `state == .idle`, so a captured value was NEVER re-read: buy Pro on the
   paywall the editor links to, dismiss it, and the editor behind stays locked
   with no way out but relaunching. Now one `EntitlementStore`.
2. NOTHING observed a sheet dismissing. Adding a spot left the Spots list it
   was launched from unchanged.
3. The Windows list reloaded ONLY on a manual pull, so arming a window on Spot
   Detail (R-2.3.1 pins it to position 1) never re-ranked it.

`AppDataStore` holds REVISIONS, never entities — caching `[Spot]` there would
be the very second source of truth this task forbids.

## FW-3 regressed to 76% and was fixed, not waived
The screens built in TASK_5.1 arrived untested. `SpotDetailViewModel` was at
**0% across 135 lines** — the Signature Moment screen's logic, never exercised.
`SpotsViewModel` and `StationPickerViewModel` were also 0%. 26 tests added;
gate green again.

## ⛔ TASK_5.1 STOPPED THE LOOP. The reason, precisely:

PRD §12.2 lists 14 screens. SIX have no view and no view model:
  · Spots (Tab 2 root)      — F-001 / E01-F01 AC1
  · Station Picker          — F-001 / E01-F01 AC3, AC6
  · Onboarding              — F-001 / E01-F01 AC11
  · Settings (Tab 3 root)   — no feature ID owns it
  · Data Sources            — no feature ID; carries R-4.2.1 attribution
  · Provenance              — no feature AC owns it

A seventh, Access Points, exists only as a SECTION inside Spot Detail; §12.2
makes it a pushed screen with its own entry point.

The app also has NO TAB SHELL. §12.2 specifies three tabs; `RootView` is a
single NavigationStack rooted at Windows.

WHAT IS NOT WRONG: `AppRoute` declares all 14 cases, it is the single source of
truth, and G-09 holds — `grep -rn "NavigationLink("` returns zero hits across
the whole target. The routing MODEL is correct. The screens are missing.

WHY THE LOOP STOPPED RATHER THAN CONTINUING:
5.2 (shared-state audit), 5.3 (deep links and lifecycle) and 5.4 (concurrency)
all audit a navigation graph with six holes in it. Auditing shared state across
screens that do not exist would produce a clean report about an incomplete app.

WHY I DID NOT BUILD THE TAB SHELL:
Tabs 2 and 3 have no screens. Wrapping `ScaffoldPlaceholder` in a `TabView`
would make Phase 3 placeholders reachable in the shipping UI — the exact defect
class already fixed four times here (.windows, .factorBreakdown, .ruleEditor,
.paywall). Building the shell first would reintroduce it on purpose.

DECISION NEEDED: build the six screens (F-001's three first — it is P0/M1 and
the first-launch path does not exist), or cut them from V1 explicitly.

Full audit with methods and evidence: docs/audits/navigation-graph.md

## PHASE 4 — every feature has been built. Three verifications are outstanding.
F-001..F-010 all implemented, tested and committed. What is NOT verified:
  · RTL (F-004 AC12, F-007 AC6, F-008 AC6) — one `ar` sweep, Phase 6.
  · StoreKit real paths (F-009) — needs App Store Connect products or a
    `.storekit` configuration.
  · Widget end-to-end store sharing (F-007) — needs code signing.
None blocks Phase 5. All three are recorded in known-issues.md.

## F-010 — what changed from what F-004 left behind
F-004 had shipped `UserNotificationScheduler` with PLACEHOLDER copy: title
"Your window opens soon", body "%@ — the window you armed is coming up." AC3
specifies "[Spot name] opens in [N] min" / "Score [S] · [tide stage], gust [G]
kt [direction]" and says "final copy, no placeholders". The copy now comes from
`LeadNotificationContent`, a pure function, so AC3 and AC5 are assertable.

AC4 did not exist at all — nothing in the app implemented
`UNUserNotificationCenterDelegate`, so tapping the notification only opened the
app. The tap now goes through the SAME `DeepLink` path as the widget.

## PHASE 4 STATUS: 🔍 NEEDS_VERIFICATION (formerly F-009's block)

## F-009 — what is proven, and what is not
PROVEN by unit test: AC1 (context headlines), AC2 (offline cache policy, both
directions), AC3 (restore, including the nothing-to-restore case), AC4
(R-4.1.3 downgrade — row counts equal, most-recent retained, deterministic on
ties), AC6 (double-tap issues exactly one purchase, held open by a gated mock
so the race is real). All against `MockPurchaseService`.

NOT PROVEN: anything that actually touches StoreKit. `Product.products(for:)`
returns nothing without either App Store Connect products or a `.storekit`
configuration file, so `StoreKitPurchaseService` has never executed. Its
verification logic (rejecting `.unverified`, honouring `revocationDate`) is
UNEXERCISED. Needs a human:
  1. Create the subscription group + two products in App Store Connect
     (com.CuongDD.TideWindow.pro.monthly / .annual), or add a local
     `.storekit` configuration and enable it in the scheme.
  2. Re-run with a StoreKit test session to exercise purchase, restore,
     Ask-To-Buy and refund-revocation paths.

## FW-6 GAP CLOSED — the contrast gate could not see filled controls
`PrimaryButtonStyle` put `colorTextPrimary` on the accent FILL. `colorAccent`
inverts light-to-dark, so in dark mode the label was near-white on light amber:
1.75:1, below WCAG AA's 3.0 for large text, on the purchase button.
`contrast-check.sh` reported PASSED throughout — every pair in its table was
text-on-BACKGROUND and none described text on a fill. New `colorOnAccent` token
(dark in both appearances) plus the pair added to the gate, negative-controlled
both ways.

## RTL BACKLOG — three ACs now waiting on one sweep
F-004 AC12 (Live Activity), F-007 AC6 (widget), F-008 AC6 (compass must NOT
mirror while its labels do). All three need an `ar` locale run. Doing them as
one Phase 6 pass rather than three partial ones — `BearingArcControl` already
pins `.layoutDirection` to `.leftToRight` for exactly this reason, so the
implementation is in place and only the verification is outstanding.

## ⛔ F-007 BLOCKER — App Group unreachable on an unsigned build

E03-F02's premise (§24.2) is that the widget reads the SAME SwiftData store the
app writes. That needs the `group.com.CuongDD.TideWindow` App Group. Both
entitlement files are written and wired in `project.yml`, and the app opens the
store through the group when it is available.

It is NOT available here, and this was verified rather than assumed:

  $ codesign -d --entitlements - TideWindow.app
    → "code object is not signed at all"

`project.yml` sets `CODE_SIGNING_ALLOWED: NO` / `CODE_SIGNING_REQUIRED: NO` with
an empty `DEVELOPMENT_TEAM` (Phase 9 is scheduled to reverse this). An unsigned
binary carries no entitlements, so
`FileManager.containerURL(forSecurityApplicationGroupIdentifier:)` returns nil
and the store falls back to the app-private container — confirmed on disk at
`.../Application/3EAA.../Library/Application Support/default.store`, with no
`TideWindow.store` anywhere under `Shared/AppGroup/`.

WHAT THIS DOES AND DOES NOT BLOCK
  · AC1 AC2 AC3 AC4 AC5 — implemented, unit-tested (11 tests), and visually
    verified via `-screen widget` (FW-16 PASS). The timeline, ranking, deep
    links, empty states and partial marker are all pure logic over injected
    data and do not touch the App Group.
  · The end-to-end path "app writes → widget reads" is INCONCLUSIVE. Never
    executed. NOT a pass.
  · AC6 (RTL under `ar`) — not yet verified. Same class as F-004 AC12.

NEEDED FROM A HUMAN (Phase 9 does this anyway, but the widget needs it sooner):
  1. Set `DEVELOPMENT_TEAM` in project.yml to a real Team ID.
  2. Remove the three CODE_SIGN* suppression lines.
  3. Register the App Group on the Apple Developer account for BOTH bundle ids.
Then re-run: launch the app once, confirm `TideWindow.store` appears under
`Shared/AppGroup/`, add the widget to the Home Screen, and capture it there.

The fallback is deliberately LOUD (`AppLogger.data.error`) rather than silent:
a store that quietly uses the private container looks perfectly healthy in the
app and produces a permanently empty widget with nothing to explain why.

## F-002 STATE
STEP 1 Domain ✅ — TideWindowDerivation (R-2.1.1) + TideInterpolation (Fritsch–Carlson,
  monotone, so midHeightMeters can never overshoot the published extremes). 18 tests.
STEP 2 ✅ — CoOpsRequest (builder enforces application=, datum from the station, metric/GMT,
  4 s timeout inside the 6 s fan-out budget) · CoOpsRequestSpacer (actor, 250 ms, reserves
  before suspending so concurrent callers get distinct slots) · CoOpsTidePredictionRepository
  (detects the HTTP-200-with-error-body trap → ERR-TID-001) · Mock alongside. 14 tests.
STEP 3 ✅ — WindowDerivationService: cancellation checkpoints before AND after the fetch (the
  second is what makes AC4/AC10 real), fetch range padded either side of the horizon so the
  first and last windows do not silently vanish, ERR-TID-001 propagates instead of collapsing
  to an empty list, unbound spot is quiet and never hits the network. 7 tests.
  SCOPE HELD: ranked ordering (R-2.3.1) stays with F-003.

⚠️ STEP 4 DECISION NEEDED. F-002's own View is the Windows ranked list — but that list is
  F-003's surface (it shows SCORES, which F-002 does not compute). Building it now means
  building it twice. Recommend: F-002 stops here at 🔍 NEEDS_VERIFICATION, and the Windows
  list is built once, in F-003, where the data it displays actually exists. Its composition
  is already decided — Windows/A won the Phase 3.5 prototype.
STEP 4-5 after: the ranked list View (its composition is already decided — Windows/A won the
  Phase 3.5 prototype: unbroken ledger, full-width score rule, Tier 0 only) and the 12 ACs.

## F-003 STATE
STEP 1 ✅ — ScoringUseCase (R-2.2.1/2/3): weights 0.50/0.30/0.20 NOT renormalised on partial
  data, so a tide-only window can never outrank a fully-scored one; circular mean via atan2,
  because averaging 350 deg and 10 deg arithmetically gives due south. Clock injected — the
  formula contains no Date(). **145/145 lines, the 100% branch coverage PRD Section 4 demands.**
STEP 2 ✅ — WindowRanking (R-2.3.1): four-key TOTAL order (score desc, start asc, locale-aware
  case-insensitive name, then id). The id key is not decoration — sorted(by:) is not stable, so
  without it two otherwise-identical windows swap between renders and the widget's "top window"
  is non-deterministic. Armed/running pin to position 1: the user committed, and demoting their
  own commitment below a better score is the app arguing with a decision it asked them to make.
  · MetNoRequest + MetNoForecastRepository + mock: User-Agent with contact info, 4-dp coordinate
  formatting, Expires honoured, If-Modified-Since replayed, 304 re-arms the expiry without
  re-parsing. 403 surfaces distinctly from an outage — it is a TOS incident that will not fix
  itself on retry. 28 new tests.

⚠️ PRD DEFECT, needs PO sign-off — the endpoint. Sections 4, 9 and 20.3 all name
  locationforecast/2.0/**compact**, which does not carry wind_speed_of_gust (complete-only,
  verified against docs.api.met.no 2026-08-11). Every gust would be nil, so the
  sustained-speed fallback would fire on 100% of samples and the app would label sustained
  wind as gust — on the number the user makes a go/no-go call on. Implemented against
  /complete. Full rationale in known-issues.md.

STEP 3 ✅ — the rule seam + WindowsViewModel.
  The seam first, because F-003 had nothing to score against: the preset chosen in Add Spot
  step 3 was captured, validated for step advancement, and DROPPED. No RuleRepository, no
  PersistedRule, and RulePreset existed only as three display strings inside AddSpotView.
  Added RulePresets (presetKey -> real WindowRule, thresholds matching the user-facing copy
  exactly), RuleRepository + SwiftData impl + mock, PersistedRule in the schema, and
  AddSpotViewModel.save() now writes the rule with the spot.
  WindowsViewModel: R-2.4.1 fan-out (one task per spot, 6 s deadline as a RACING TASK — see
  known-issues; a wall-clock comparison is dead code under an injected FixedClock and never
  fires on a stalled network), R-2.2.3 degradation so a forecast outage costs CONFIDENCE and
  not the answer, AC6 banner over a working list, R-2.5.1 per-spot 10-minute bypass limiter,
  AC1 near-miss CTA target, AC12 textual compass. 13 new tests.

STEP 4 ✅ — WindowsView + WindowRow, composition Windows/A. Wired into RootView (both the
  tab root and the .windows route resolve to ONE builder). FW-16 PASSED: 4 renders captured
  AND read, 7/7 verdicts in .claude/visual/windows/MANIFEST.md.

  FIVE defects found by reading pixels, all of which passed every mechanical gate:
    1. -screen Windows (capitalised) rendered UNKNOWN SCREEN and the capture reported
       "4 of 4 distinct" and exited 0 — distinctness cannot tell content from an error page
    2. .windows resolved to the Phase 3 placeholder, so the real screen sat underneath it
    3. the fixture gave all 4 spots the same rule and station, so every track rendered
       full-width — the gate would have passed on a render that could not show the one
       property being graded
    4. .background() painted a grey band floating in a white screen; the empty state also
       floated to vertical centre against the vocabulary's top-alignment rule
    5. AX5 truncated the time range to "09:42-..." — the END of every window, on the screen
       whose whole job is the answer. Fixed with AnyLayout H->V at accessibility sizes.

  FW-13 returned FALSE and was right: accent was filled on every .go row, three amber
  masses on one screen, contradicting ux-behavior.md 15.4 ("the ONLY row whose bar is
  filled in colorAccent") and the vocabulary's single-emphasis rule. Accent is now
  position-1 only. Recorded as DV-02 in the vocabulary's new Decision Log.
  FW-14 ok, with one documented deviation (DV-03): the score track does not route through
  AppMotion.respecting, because that substitutes a 0.18s easeInOut and AC7 requires the bar
  be SET instantly. A token's own named fallback beats the generic rule.

  ⚠️ PROCESS: FW-13/14 are type:prompt. gate-run.sh reports them INCONCLUSIVE by design.
  Under the standing no-subagent instruction they were applied by the main loop reading the
  PNGs. Pixel basis obtained; reviewer INDEPENDENCE not. Dispatch @ui-reviewer to get it.

STEP 5 ✅ — the remaining edge ACs.
  AC3 boundary: already covered by ScoringUseCaseTests (20.0 hard cutoff, 19.9, 70, 40).
  AC5 permission + AC8 memory: both are ABSENCE requirements, so they are asserted
    STRUCTURALLY (WindowsContractTests) — the ViewModel has no notification dependency to
    prompt with, and retains no ForecastSample for a memory warning to release. Both were
    NEGATIVE-CONTROLLED: adding `notificationWarmup` and `sampleCache` properties made them
    fail, and the properties were reverted. A test that cannot fail is not a mechanism.
  AC9 outcome prompt: OutcomeRepository + SwiftData impl + mock + PersistedWindowOutcome,
    OutcomeViewModel, OutcomePromptView. A dismissal records that the window was ASKED about
    (so the prompt never reappears) and writes NO WindowOutcome — "asked and declined" and
    "asked and answered" are different facts and only the second belongs in the calibration
    set behind RK-14. 9 tests.
  FW-16 PASSED for outcomePrompt: 4 renders captured AND read, 7/7 verdicts.

⛔ AC11 IS BLOCKED, not done. tidewindow://window/{uuid} names a WINDOW; .spotDetail needs
  the SPOT that owns it. The old code passed the window's UUID as the spotId with a comment
  claiming "the router resolves it" — nothing did — and MY OWN TEST ASSERTED THAT DEFECT.
  A test encoding the code's mistake actively defends the bug. DeepLink.Resolution now has
  .needsWindowLookup so the type can SAY unresolved. Real resolution needs PersistedTideWindow
  (Phase 5 / F-005); windows are derived in memory today.

STEP 6 ✅ — window persistence, which unblocked AC11 AND is a hard prerequisite for F-004
  (its AC1, AC9 and AC10 all need a window to survive a refresh). Built rather than skipping
  to F-004 and blocking there — the loop's own rule: do not attempt an adjacent task that
  depends on the blocked one.
  PersistedTideWindow + WindowRepository. `upsert` matches on DERIVED IDENTITY (spot + start +
  end, whole seconds) not on the UUID R-2.1.1 mints fresh each derivation — otherwise every
  refresh orphans the deep link, the Live Activity and the outcome. Two behaviours fall out:
  a refresh no longer DISARMS an armed window (stored status wins over the re-score), and a
  window that stops deriving is deleted if uncommitted but VOIDED if armed (§9.2).
  Tested against the mock AND the real repository on an in-memory container — the mock
  reimplements the rule rather than wrapping it, so testing only the mock proves nothing
  about what ships. 208 tests, 27 suites.

⚠️ FW-16 WAS DESTROYING ITS OWN EVIDENCE. gate-run.sh never read the registry's `verify`
  field (present since v26.2), so the gate ran the capture alone and exited 0 unread — the
  exact P1-4 defect its own note claims was fixed. And `check` being a re-capture meant the
  phase sweep OVERWROTE the verdict table it was reporting as passed.
  **Commits dee708d and bb88d8e say "FW-16 PASSED" and contain a BLANK manifest.** The
  renders were read and the verdicts written; the sweep between writing and committing
  erased them. True when claimed, false in the artifact.
  Three fixes, each negative-controlled: gate-run honours `verify`; a capture preserves a
  completed verdict to MANIFEST.superseded.md; and `check` is now `--ensure`, which never
  captures and never writes. All three outcomes verified distinct — PASS / FAIL (captured
  but unread) / INCONCLUSIVE (never captured).

STEP 7 ✅ — AC12 RTL VERIFIED against a real render (.claude/visual/windows-rtl/), taken
  directly since the capture script has no RTL axis. All four clauses pass with NO code
  change: the bar fills right-to-left, name/verdict lead from the right, the bearing is TEXT
  not a glyph, and monospaced times stay LTR inside an RTL row. The reason it passed is worth
  keeping: an unmirrored arrow under RTL points at the OPPOSITE bearing — a wrong answer, not
  a layout artefact — and AC12 forbids the glyph, so there was nothing to get wrong.
  Not covered: Arabic STRINGS (Phase 6) and RTL × AX5.

  Also fixed the ContextSlice advisory, which had been crying wolf since session 1:
  .claude/context/.prd-snapshot/ is a derived cache and was TRACKED IN GIT, so a checkout
  could restore a stale prev/ and the next diff called every section "[REMOVED]" — 119 stale
  flags at peak. Untracked + gitignored. Negative-controlled: a real one-line §8 edit now
  reports exactly 1 section, not 30.

REMAINING on F-003 before DONE: AC7 (reduce motion) and AC10 (scroll restore) are
  implemented and READ IN RENDERS but not unit-tested. Both are View-state behaviours.

## F-004 STATE (E03-F01 Live Activity)
STEP 1 ✅ — ArmWindowUseCase. R-3.1.1's arithmetic and preconditions as PURE functions:
  activityStart = max(now, startAt − lead), clamped to endAt − 8 h (HIG-01), staleDate =
  endAt + 15 min. Kept out of ActivityKit entirely, because ActivityKit is unavailable in a
  unit test process — every assertion about the 8 h cap would otherwise be INCONCLUSIVE
  forever, and the cap is the thing the SYSTEM rejects a request over.
  Two deliberate design calls, both tested:
    · `areActivitiesEnabled` is NOT a precondition. AC6 requires the window to arm anyway —
      the lead notification is what the user depends on, and refusing over a preference
      would take it away.
    · `actualLeadMinutes` is DERIVED from the clamped start, not read back from settings.
      AC3's footnote says "5 hours", not the 3 the user configured.
STEP 2 ✅ — LiveActivityCoordinating + NotificationScheduling protocols, mocks, and the real
  UserNotificationScheduler. The notification protocol is deliberately NARROW: its only
  scheduling method is scheduleLeadOnly, and scheduling REPLACES under one shared identifier,
  so R-3.2.1's post-condition (at most 1 pending request, ever) holds by construction.
  16 new tests. 224 total in 29 suites.

⚠️ I wrote a test that could not fail and caught it before committing — see known-issues.
  The replacement reads the protocol declaration and counts scheduling requirements, and was
  negative-controlled TWICE (the first control broke the build, which proves nothing).

STEP 3 ✅ — ArmWindowViewModel. The four side effects and, critically, their ORDER.
  AC4 replace: the old Activity ends .immediate BEFORE the new one is requested.
  AC5 permission: the app's own pre-prompt precedes the system prompt; "Not now" never
    spends the one-shot system prompt; a denial still arms AND still starts the Activity;
    never re-prompts.
  AC6: Live Activities disabled is NOT a failed arm — the window arms, the lead notification
    schedules, and the user gets an informational notice with no error haptic.
  AC10: reconcileOnLaunch ends Activities whose window is gone or no longer committed, and
    LEAVES a genuinely armed one alone (an overzealous reconcile would disarm on every launch).
  Store is written BEFORE the Activity is requested: a crash between them leaves an armed
  window the next launch reconciles, rather than a countdown for a window with no record.
  15 new tests. 239 total in 30 suites. Coverage 90%.

⚠️ MY AC4 TEST DID NOT TEST ORDERING — caught and fixed before commit. Two separate
  started/ended arrays produce IDENTICAL results for end(A)→start(B) and start(B)→end(A),
  and the defect lives entirely in the interval between them. Mock now keeps ONE interleaved
  event log; negative-controlled by inverting the ViewModel. See known-issues for the general
  rule: an AC saying "before"/"then"/"at no instant" cannot be verified from end state.

STEP 4 ✅ — the widget extension. project.yml target (app-extension, embed: true), shared
  TideWindowActivityAttributes compiled into BOTH targets, NSSupportsLiveActivities in the
  app Info.plist, the real ActivityKit LiveActivityCoordinator, and the Lock Screen plus all
  three Dynamic Island presentations.
  Code signing being OFF did NOT bite — an app-extension builds and embeds unsigned for the
  simulator. Phase 9 still has to reverse it for the archive.
  HIG-03 shaped the presentations: no Button, no bordered label, no chevron — nothing that
  RESEMBLES a control, since none is pressable. The whole presentation is the tap target and
  it lands on tidewindow://window/{id}.
  The band is TimelineView(.periodic), not withAnimation: the extension is not running
  continuously, so an animation would freeze the moment the process suspends. AC7's
  reduce-motion fallback (discrete steps) is therefore the DEFAULT and the 1 s cadence is the
  enhancement.

⚠️ TWO defects caught in this step, both logged:
  1. BUILD SUCCEEDED on an app that could not INSTALL — the extension Info.plist lacked
     CFBundleExecutable, and installd refuses the whole APP for it. Nothing in the compile
     stage reads that key; the UI test launch is what caught it.
  2. I hardcoded scoreAtArm: 0 and datum: "MLLW" into the Activity attributes. Zero is not a
     frozen score, and Great Lakes stations publish LWD — a hardcoded datum puts a WRONG
     datum next to a RIGHT height (AP-05). Protocol widened; both now plumbed and asserted.

STEP 5 ✅ — Spot Detail, which HOSTS the arm CTA. Built after asking: §15.4 puts the CTA on
  Spot Detail, which the PRD assigns to F-006 (P1/M2) while F-004 is P0/M1 — a P0 depending on
  a P1 screen. User chose to build Spot Detail now. (I had earlier said Spot Detail was F-005;
  it is F-006. F-005 is Access Point Discovery.)
  SpotDetailViewModel + TideCurveCanvas + SpotDetailView + ArmPrompts (AC4 dialog, AC5
  pre-prompt sheet). WindowRepository gained windows(forSpot:) so the screen shows the NEXT
  window when no window is focused — the ordinary path in from the Spots list.
  FW-16 PASSED for spotDetail: 4 renders captured AND read, 7/7 verdicts.

  Rejection R-4 FIXED: the Window Band is clipped UNDER the curve, so its top edge is the
  water surface, instead of the full-height column both prototypes drew.

  ⚠️ THREE RENDERS to satisfy the binding test, and the middle one was a REGRESSION.
  The vocabulary requires the band to be the brightest element present. I raised the band's
  opacity 0.30 → 0.55 → 0.85; at 0.85 the band and the accent-filled CTA became the SAME
  solid amber — literally the "two competing amber masses" the vocabulary already recorded
  against this prototype. Opacity was the wrong lever. The Arm CTA is now filled in
  colorPrimary: still a filled primary action (UX-3), but the accent belongs to the band.
  Recorded as DV-04.

  ⚠️ FOUR defects the renders caught, none visible to a gate:
    1. AppError.validationFailed rendered the RULE EDITOR's copy — "Enter a gust cutoff above
       the comfort limit." — for ANY validation failure anywhere in the app. Split into a
       generic string and a rule-specific one.
    2. The fixture bound every spot to a station up to 76 km away, beyond R-1.1.1's 40 km
       limit — a binding the app itself would refuse to create. Now bound to the real nearest
       stations (all within 6.3 km), from the bundled CO-OPS snapshot.
    3. The -screen fixture id did not match FixtureData, so the screen rendered an error.
    4. AX5 truncated the readouts to "… m…" and "… sc…", deleting the height and the score.
       THIRD screen this session needing an AnyLayout H→V at accessibility sizes — logged as
       a pattern, with a Phase 6 sweep recommended.

STEP 6 ✅ — F-004's remaining ACs.
  AC3: the clamp footnote reports the ACTUAL lead after the 8 h cap (2 h from a 3 h request
    on a 6 h window), not the configured one. Shown only when the cap actually bit.
  AC7: fixed a defect that affected EVERY BUTTON IN THE APP — see known-issues.
    AppMotion.respecting only swaps the animation CURVE; the scaleEffect value still changed,
    so reduce-motion users were still getting a moving button. Now the VALUE is gated.
  AC9: disarmIfInvalidated() ends the Activity, cancels the lead and tells the user when a
    voided window is detected — and deliberately does NOT auto-re-arm onto another window.
    My first version guarded on armedWindow()?.status == .voided, which CANNOT FIRE because
    that query filters to .armed/.running by definition. Negative-controlled.
  244 tests in 31 suites. Coverage 82%.

F-004 AC STATUS: AC1-AC11 covered. AC12 (RTL Live Activity render) NOT verified — the
  Activity renders in the system's own process on a real Lock Screen, so the -screen capture
  harness cannot reach it. Needs a device or a widget preview; recorded, not claimed.

⛔ F-004 AC12 IS A MANUAL GATE. The Live Activity renders in the SYSTEM's process on a real
  Lock Screen / Dynamic Island, so -screen cannot navigate to it and simctl cannot photograph
  it. Needs Xcode's Live Activity preview canvas with an RTL environment, or a device set to
  Arabic. Everything statically reasonable was done (system-owned countdown, textual bearing,
  mirrored ZStack) — but reasoning about a layout is not seeing it, which is FW-16's point.
  F-004 stays open on AC12 alone.

## F-005 STATE (E01-F02 Access Point Discovery)
STEP 1-2 ✅ — OverpassRequest + OverpassAccessPointRepository + mock. 15 new tests.
  AC1 empty vs AC3 error kept DISTINCT — Overpass answers a rate-limited query with HTTP 200
    and a "remark": reading the status alone shows "OpenStreetMap has nothing tagged near
    here" when the truth is "we were rate limited". A lie about the map.
  AC3 backoff 60 s, armed by 429/504 AND by the 200-with-remark path. My first version threw
    for the remark WITHOUT arming it — the app would have retried a load-shed volunteer
    instance immediately and forever.
  AC4 sorts BEFORE capping at 20 — capping an unsorted list keeps whichever twenty Overpass
    emitted first, which across 1.5 km is arbitrary.
  AC5 attribution travels ON the datum (the entity already carried the field), so a View
    cannot render a point without it.
  Wrote StubURLProtocol so the backoff is TESTABLE — the first attempt asserted the constant,
  which is true whether or not the backoff works. Negative-controlled.

STEP 3-4 ✅ — AccessPointsViewModel + AccessPointSection, wired into Spot Detail below the
  Arm CTA. It fills the space §15.4 reserved for Tier 2, which the previous capture showed
  deliberately empty.
  Its OWN view model, not more state on SpotDetailViewModel: ERR-OSM-001 says a failure
  degrades ONE SECTION, and folding it in would put a volunteer-run third-party service on
  the path of the tide curve.
  AC1 empty / AC3 error+Retry / AC4 capped footnote / AC5 attribution OUTSIDE the state
  switch so it renders in all three states. Idempotent load — Overpass is not re-asked on
  every render (R-4.2.2 refreshes on a 90-day cadence).
  7 new tests. 266 total in 33 suites. Coverage 82%.
  FW-16 PASSED on spotDetail with the section present — FIRST pass on that screen with NO
  defects found, and the five fixes from the previous pass all hold.

⚠️ AC5 IS NOT VISUALLY VERIFIED. Four fixture access points push the ODbL line below the
  fold in all four renders. Structurally guaranteed (outside the switch) and asserted at the
  data level, but not seen. Close with a scrolled or empty-state capture at Phase 6.

⚠️ PROCESS: my habitual `rm -rf .claude/visual/<screen>` before capturing DEFEATS the
  MANIFEST.superseded.md preservation added in v26.7 — the safety net had nothing to catch.
  The prior verdict survived only because it was committed. Dropping the rm.

NEXT: F-006's remaining scrubber polish and Tier 2 factor breakdown, or F-007+ down the list.
  F-004 still blocked on AC12 (manual gate). F-005 needs the AC5 capture.

## ACTIVE_CONTEXT_SLICES
.claude/context/design-vocabulary.md — **the operative contract for every View from here on**
(23 rules, 7 rejections, decided against rendered pixels) · .claude/context/design-direction.md
(the thesis, for anything the vocabulary is silent on) ·
.claude/context/features/e01-f01-spot-capture-station-binding.md (F-001's 12 P0 ACs)

## INTERRUPTED_FILE
none

## LOOP BOUNDS
MAX_TASK_ATTEMPTS 3 · MAX_GATE_RETRIES 2 · MAX_CONSECUTIVE_TASKS 8 · MAX_BUILD_FAILURES 3
Consecutive tasks this run: 2 (F-005 STEP 3-4). Build failures: 1 (ISO8601DateFormatter is not
Sendable under strict concurrency — fixed with a DateFormatter rather than by asserting
nonisolated(unsafe) over a guarantee the SDK declines to make). Test failures: 2, and BOTH
were my test's arithmetic, not the parser — wrong epoch literal for 2026-08-11T12:00:00Z.

F-001 remaining:
  STEP 2 — DONE. SwiftDataSpotRepository + PersistedSpot/PersistedStation + AppDatabase.
    Spots now persist. Only the two models F-001 needs exist; the other four arrive with the
    features that use them.
  STEP 5 — AC status, honestly:
    ✅ AC2 OFFLINE · AC3 BOUNDARY · AC4 CONCURRENT · AC5 PERMISSION · AC6 ERROR_RECOVERY ·
       AC9 UNSAVED_CHANGES · AC11 DEEP_LINK — all covered by tests, 59 passing.
    ✅ All three steps now RENDERED and read on device (7 archived captures + MANIFEST).
    ⏳ AC1 EMPTY_STATE — needs SpotsView, a screen that does not exist. Arguably not F-001's.
    ◐ AC7 ANIMATION — the H-04 MECHANISM is now verified and pinned (MotionTokenTests):
       AppMotion.respecting returns AppDuration.fast and differs from the normal animation.
       Fixed a generator defect doing it — the fallback was a hardcoded 0.15s against the
       PRD's 0.18s. NOT verified: that each View actually reads the environment and that the
       rendered result crossfades. That needs a reduceMotion run, and a screenshot cannot
       show an animation — so this stays partial rather than being called done.
    ⏳ AC8 MEMORY_PRESSURE — wants Instruments or a device; treat a unit test here with suspicion.
    ◐ AC10 INTERRUPTED_FLOW — restore REWRITTEN (the first version was write-only and restored
       nothing). Four values stored; restoreIfNeeded rebuilds the flow with no network call and
       keeps the user's station choice. 5 tests. NOT verified on device: simctl terminate+launch
       destroys the scene session, so it cannot test AC10 — that needs a real background/
       foreground cycle, not a relaunch.
    ✅ AC6 also now surfaced in the UI — ERR-GEO-001 was invisible; "Next" looked dead.
    ✅ §16.3 SEARCH FIELD built and verified on device — PlaceSearchService protocol,
       MKLocalSearch impl, mock. AC5's "search AND manual pin placement" is now fully true:
       "Bodega Bay" → 3 disambiguated results → binds to Bodega Harbor entrance 9415625 at
       5.1 km. Noted for Phase 6: the map compresses to a strip while results show.
    ⏳ AC10 device check still outstanding: coordinate-tap driving is unreliable at that zoom.
       The right tool is an XCUITest with accessibility identifiers.
    ✅ AC12 RTL — verified on step 1: chrome mirrors, text right-aligns, map correctly does
       NOT mirror (§20.6 exception). Steps 2-3 under RTL still uncovered.
    ✅ Dark mode rendered and read for the first time — elevated-dark tiers confirmed (HIG-02).
    FW-16: PARTIAL — 2 of 4 render axes (Light/Dark), step 1 only. AX5 Dynamic Type and
       steps 2-3 under RTL uncovered. Recorded as partial, never as passed.
       FW-3/13/14 remain INCONCLUSIVE (agent gates).
  Steps 2 and 3 of the flow are BUILT BUT NOT YET CAPTURED — only step 1 has been rendered and
    read. Capturing them needs a pin placed, so it needs UI-test driving rather than -screen.
  FW-3 coverage, FW-13/FW-14 (agent judgments) and FW-16 remain INCONCLUSIVE, never passes.

---

## Prototype Screens — TASK_3.5.1

Three screens, three different SHAPES. Chosen so the vocabulary they produce
governs the other seventeen.

| Role | Screen | Why this one |
|---|---|---|
| **Signature** | **Spot Detail** (tide curve + Window Band) | `design-direction.md` names The Window Band as the single signature moment, and this is the only screen it lives on in-app. If the band is not the brightest element here, the direction has failed at its own centre. |
| **Densest** | **Windows** (ranked verdict list) | Carries the most at once — spot name, score bar, verdict label, time range, rationale, day boundary — at up to 400 rows. It is also the screen Phase 4 replicates most: every list in the app inherits its row rhythm. Density is where a visual language either holds or collapses. |
| **Emptiest** | **Provenance** (station · datum · fetch times, medium sheet) | Sparsest content in the app: a station ID, a datum string, two timestamps. Picked over the zero-states deliberately — §14.6 already fixes every empty state's symbol, headline and CTA, so prototyping one would re-derive settled copy. Provenance has NO composition spec at all, it is the most concentrated expression of the thesis ("an instrument that shows its work"), and it sets sheet vocabulary for the 6 of 14 routes that present as sheets. |

**Shape check** — chart-with-pinned-CTA · scrolling list · small read-only sheet.
No two are the same shape, so none of the three teaches only what another already did.

**Deliberately NOT prototyped**: Rule Editor. It is the most complex screen (5+
decisions, progressive disclosure), but §5.4 already specifies its disclosure
order and §16.1 its gesture vocabulary. Prototyping a screen whose hard decisions
are already made spends the budget without buying information.

## COMPLETED_THIS_SESSION
- e33d5e8 | TASK_3.3 app entry, AppRoute, DI, `-screen` gate — verified on simulator both paths
- 8f9b9be | TASK_3.4 design system — 11 colour sets, generated AppMotion, SurfaceTier
- 5f465c8 | TASK_3.5 domain layer — AppError (17 codes), ViewState, entities, 5 repo protocols
- 61b0c87 | TASK_3.6 security layer — actor KeychainManager, un-loggable coordinates
- f7ec6b3 | TASK_3.7 + 3.8 → **Phase 3 COMPLETE**, 24 Swift files, 16 tests, 6 gates green

## NEXT_ACTION
Phase 3.5 — Visual Language Prototype (FW-19). Renders alternatives for selected screens and
extracts `design-vocabulary.md`. Note the workflow's own thinking-budget rule: **Phase 3.5 is a
"think hard" phase** — composition choice is a judgment call, and the budget is inherited by
subagents and by compaction.

## CARRIED DECISIONS AND OPEN ITEMS
1. **Bundle ID** is `com.CuongDD.TideWindow`; PRD §4 still says `com.tidewindow.ios`. Update the
   PRD before Requirements Lock. Phase 6 App Group / widget / Live Activity ids derive from the
   real value.
2. **Signing disabled until Phase 9** — marked block in `project.yml`. Archiving fails until reversed.
3. **PRD §6.1 "no incumbent ships a Live Activity" is false** (Fish & Tides, TidesPro, Tide Guide).
4. **PRD-G-14 not signable on the design direction alone** — 2 of 4 HIG anchors are corroborated,
   not fetched; Apple's HIG renders client-side.
5. **PRD §9.4 placeholder copy**: several messages name "[station name]", which `AppError` cannot
   supply. Shipped the accurate arg-free form; Phase 4 adds name-carrying variants.
6. **Two framework gate defects logged** to `.claude/agent-memory/known-issues.md`:
   FW-4 force-unwrap regex (false positive on `!x.isEmpty`, false negative on `)!`), and
   `security-scan.sh` scanning an unrelated app's binary from DerivedData.
7. Simulator destinations **must include `OS=`** or they do not resolve on this machine.

## GATE RESULTS — Phase 4, run 2026-08-12 01:40
FW-1 ✅ · FW-3 ✅ · FW-4 ✅ · FW-8 ✅ · FW-10 ✅ · FW-11 ✅ · FW-12 ✅ ·
**FW-16 ✅ — and for the first time actually VERIFIED rather than merely captured.**
= 12 passed, 0 failed. FW-13 · FW-14 ⊘ (type:prompt).
conformance.sh: 60 checks, 0 failed. The completed manifest now SURVIVES a full phase sweep.

## GATE RESULTS — Phase 4, run 2026-08-12 00:20
FW-1 ✅ · FW-3 ✅ **89% on Domain+ViewModel (1092/1214)** · FW-4 ✅ · FW-8 ✅ · FW-10 ✅
FW-11 ✅ · FW-12 ✅ · **FW-16 ✅ windows + outcomePrompt** · = 12 passed, 0 failed.
FW-13 · FW-14 ⊘ at the runner (type:prompt). Rubrics applied by the main loop against the
  renders; verdicts in each screen's MANIFEST.md. Independence not obtained — see below.
conformance.sh: 60 checks, 0 failed.
**Phase 4 stays open — F-003 AC11 blocked, and F-004..F-010 remain.**

## GATE RESULTS — Phase 4, run 2026-08-11 22:40
FW-1 ✅ · FW-3 ✅ **89% on Domain+ViewModel (1056/1182)** · FW-4 ✅ · FW-8 ✅ · FW-10 ✅
FW-11 ✅ · FW-12 ✅ · **FW-16 ✅ windows** · plus 4 more = 12 passed, 0 failed.
FW-13 · FW-14 ⊘ at the runner (type:prompt — a shell cannot decide them). Rubrics applied
  by the main loop against the renders; verdicts in .claude/visual/windows/MANIFEST.md.
  FW-13 returned false once and the fix is in this commit.
**Phase 4 stays open — F-003 STEP 5 and F-004..F-010 remain.**

## GATE RESULTS — Phase 4, run 2026-08-11 20:15
FW-1 ✅ · FW-3 ✅ **92% on Domain+ViewModel (705/762)** · FW-4 ✅ · FW-8 ✅ · FW-10 ✅
FW-11 ✅ · FW-12 ✅ · plus 3 more = 10 passed, 0 failed.
FW-13 · FW-14 ⊘ model-judgment gates — they grade a SCREEN, and this step added no View.
  Dispatch them with the Windows list, not against domain code they cannot see.
FW-16 ⊘ needs SCHEME + SCREEN — same reason, no new screen to capture.
**None of the four inconclusives is a pass. Phase 4 stays open.**

FW-3 itself was broken in four ways and reported 40% FAIL on a green suite —
fixture-shadowed project discovery, Xcode 26 .xcresult location, a whole-target
denominator PRD Section 4 never asked for, and a default simulator that does not
exist on this host. All fixed at source, negative-controlled, logged.
