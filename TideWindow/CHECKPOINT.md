# CHECKPOINT — Session State
> LAST_UPDATED: 2026-08-11 11:32:26

## CURRENT_POSITION
PHASE: 3 | TASK_ID: 3.3 | TASK_NAME: create-app-entry | STATUS: WAITING (loop bound — see below)

## ACTIVE_CONTEXT_SLICES
.claude/context/domain-model.md (PRD §9–§10: 9 entities, 2 state machines, 20 domain rules,
17 error codes, SwiftData @Model code) · .claude/context/design-direction.md (TASK_3.4 token
block + GATE 8 exception) · .claude/context/design-system.md (§12 AppRoute, §13 components +
service protocols, §14 motion)

## INTERRUPTED_FILE
none

## LOOP BOUNDS
MAX_TASK_ATTEMPTS 3 · MAX_GATE_RETRIES 2 · MAX_CONSECUTIVE_TASKS 8 · MAX_BUILD_FAILURES 3
Consecutive tasks this run: **7 of 8** (2.1, 2.2, 2.3, 2.4, 2.5, 3.1, 3.2)
⏸ Paused one short of MAX_CONSECUTIVE_TASKS at a clean committed boundary rather than starting
TASK_3.3 — which writes AppRoute (14 cases), AppDependencies, AppRouter and the F-02 `-screen`
gate — and hitting the bound mid-task. Resume with `/go`.

---

## Architecture Plan v4.3 — TideWindow (TASK_3.1)

**Shape**: MVVM + Clean Architecture, protocol-first. The hard rule that makes the scoring
engine testable: **Domain imports neither SwiftUI nor SwiftData** (PRD §8). Domain entities are
pure structs; the `@Model` classes in §10.1 are *Data-layer persistence types* that map to them.
This split is deliberate and is the reason `ScoringUseCase` can be a pure function.

### Domain Layer — zero framework imports
- **Entities** (pure structs, `Sendable`): `Spot`, `Station`, `TideExtreme`, `WindowRule`,
  `TideWindow`, `ForecastSample`, `AccessPoint`, `WindowOutcome`, `UserSettings`
- **Value types**: `SpotStatus`, `StationType`, `ExtremeKind`, `StagePhase`, `LightPreference`,
  `WindowStatus`, `Verdict`, `WindowConfidence`, `AccessKind`, `Assessment`, `UnitSystem`,
  `Entitlement`, `SurfaceTier`
- **Repository protocols** (§13.2): `SpotRepository`, `TidePredictionRepository`,
  `ForecastRepository`, `AccessPointRepository`, `StationIndex`
- **Use-case protocols**: `WindowDerivationUseCase` (R-2.1.1), `ScoringUseCase` (R-2.2.1–R-2.2.3),
  `RankingUseCase` (R-2.3.1), `ArmWindowUseCase` (R-3.1.1)
- **`Clock` protocol** — `SystemClock` / `FixedClock(at:)`. **Mandatory injection**: R-2.2.1's
  post-condition says the same inputs always produce the same score, with no clock read inside
  the formula. A `Date()` anywhere in scoring breaks determinism and UT-202.

### Data Layer
- **Persistence**: the nine `@Model` classes verbatim from PRD §10.1 + `AppDatabase`
  (ModelContainer, private CloudKit `.automatic`), plus `*Mapper` types Domain ⇄ `@Model`
- **Repositories** (impl + Mock side by side): `SwiftDataSpotRepository`,
  `CoOpsTidePredictionRepository`, `MetNoForecastRepository`, `OverpassAccessPointRepository`,
  `BundledStationIndex`
- **Network**: `URLSession` + endpoint builders. Two TOS obligations are enforced **at the
  request-builder layer, not the call site** (R-1.1.2, §20.3): MET Norway coordinates truncated
  to 4 dp, and the identifying `User-Agent`. `CoOpsRequestSpacer` actor enforces the 250 ms
  minimum spacing. `NetworkMonitor` (@Observable over NWPathMonitor).

### Presentation Layer
- `@Observable @MainActor` ViewModels, **zero SwiftUI imports**, one per §12.2 screen:
  `WindowsViewModel`, `SpotDetailViewModel`, `FactorBreakdownViewModel`, `ProvenanceViewModel`,
  `SpotsViewModel`, `AddSpotViewModel`, `StationPickerViewModel`, `AccessPointsViewModel`,
  `RuleEditorViewModel`, `OutcomeViewModel`, `SettingsViewModel`, `DataSourcesViewModel`,
  `PaywallViewModel`, `OnboardingViewModel`
- Views: body < 150 lines, extract aggressively

### Infrastructure
- `AppDependencies` — `@Environment(AppDependencies.self)`, **not a singleton** (§8). Holds every
  repository, use case, `Clock`, `LiveActivityService`, `NotificationScheduler`,
  `EntitlementService`, `AnalyticsService`.
- `AppRoute` — 14 cases verbatim from §12.1 + `SpotPrefill`, `PaywallContext`, `OnboardingStep`.
- `AppError` — 17 cases from the §9.4 taxonomy, `LocalizedError` + `Equatable` + `isRetryable`
- `AppState` — @Observable @MainActor

### Shared components to create in TASK_3.4
`ViewState<T: Equatable>` · `TideSkeletonView` (**not** a generic SkeletonView — PRD names the
flat-baseline-resolving-into-curve behaviour) · `EmptyStateView` · `ErrorStateView` ·
`PrimaryButtonStyle` / `SecondaryButtonStyle` · `AppMotion`/`AppSpring`/`AppDuration`
(**generated**) · `HapticFeedback` · `MeasurementText` (AP-05 enforcement) · `SurfaceTierModifier`
(AP-02 enforcement) · `KeychainManager` + `AppLogger` (TASK_3.6)

### Three deviations from the generic Phase 3 template, with reasons
1. **No `DestructiveButtonStyle`.** §13.1 lists only Primary and Secondary. The single
   destructive action in the app (delete a spot) lives behind a `.confirmationDialog`, whose
   destructive role is system-styled. Creating a third style would breach the single-accent
   constraint and GATE 8 ("used ≥2 times").
2. **`SkeletonView` → `TideSkeletonView`.** The direction's premium-signal #3 specifies a flat
   1.5pt baseline that resolves into the real curve, so the screen's shape never changes between
   skeleton and content. A generic shimmer rectangle is a different component.
3. **`Localizable.strings` → `Localizable.xcstrings`.** TASK_3.7 already mandates the String
   Catalog; the TASK_3.2 tree diagram still says `.strings`. Catalog wins.

### Open item for TASK_3.3 — `AppRoute` raw values
The F-02 gate needs `AppRoute(rawValue:)` so `ui-visual-capture.sh` can address one screen. The
PRD's `AppRoute` has associated values (`spotDetail(spotId:focusWindow:)`), so it cannot be a
plain `RawRepresentable`. Plan: keep the PRD enum exactly as specified and add a **separate**
`ScreenIdentifier` enum (`windows`, `spotDetail`, `ruleEditor`, …) that maps to a representative
route with fixture data in DEBUG only. This satisfies the gate without deforming the navigation
contract that G-09 checks. Unrecognised value → obvious error screen, never a silent fall-through.

---

## COMPLETED_THIS_SESSION
- 11:02–11:05 | /init-prd: PROGRESS.md, PROJECT_CONTEXT.md, 16 context slices | 2476dd6
- 11:20 | /design-direction RATIFY MODE — FW-GATE-15 PASSED | 03d0ade
- 11:35 | Phase 2 complete: XcodeGen, 3 targets, FW-1 + FW-17 green, all tests pass | af6b635
- 11:35 | TASK_3.1 architecture plan (this block) | pending commit

## NEXT_ACTION
TASK_3.2 create-folder-structure — one atomic scaffold step, one checkpoint when the whole tree
exists (not per folder). Then TASK_3.3 create-app-entry.

⚠️ Carried decisions: bundle ID is `com.CuongDD.TideWindow` (PRD §4 disagrees, needs updating) ·
signing disabled until Phase 9 (marked block in project.yml) · simulator destination must include
`OS=` or it will not resolve.
