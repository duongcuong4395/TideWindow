# Design System — TideWindow
> Slice of PROJECT_CONTEXT.md | Read when coding UI/Views, animation, components
> Source: PRD §0.3 (Colour Palette), §12 (Screens & Navigation), §13 (Component Catalog + Service Protocols), §14 (Motion Language & Emotion Contract), §15 (UX & Design Requirements incl. 15.3 Design System)
> ⚠️ §14 is the ONLY source for AppMotion.swift — generate it with scripts/gen-motion-tokens.sh, never by hand (Phase 3 TASK_3.4).
> Regenerated 2026-08-11 after TASK_3.4 amended §14.3 (explicit windowBandFill tick, un-bolded stagger value).

### 0.3 Color Palette (for AppColors.swift)

> 6-character hex codes, NO #. Every hex below traces to the colour-mood rationale in Section 0.5.3 — see the "Traces to" column. Verify contrast ratio ≥ 4.5:1 (WCAG AA) between colorTextPrimary and colorBackground. Tool: Xcode Accessibility Inspector.

| Token Name | Light Mode (hex) | Dark Mode (hex) | Usage | Traces to 0.5.3 |
|---|---|---|---|---|
| colorPrimary | 0B5C7A | 4FC3E8 | Tide curve stroke, water-level values, NavigationBar tint, links | Primary hue family: marine cyan-blue = the water itself |
| colorSecondary | 14708C | 6ABBD6 | Station chips, datum labels, secondary curve fills, segmented control | Same hue family, one step desaturated — hierarchy without a second hue |
| colorBackground | F7F9FA | 0B1116 | Screen background — Tier 0 (base) | Cool-neutral, blue-shifted grey; dark base is the "recede" tier per HIG base/elevated |
| colorSurface | FFFFFF | 151D23 | Spot rows, window cards, grouped content — Tier 1 (elevated) | Elevated-dark: hierarchy carried by background lightness, not shadow |
| colorAccent | C25E00 | FFA94D | THE single accent. GO verdict bar, primary CTA, armed-window marker | Burnt amber = the only warm hue in a cold palette; reserved for "act on this" |
| colorOnAccent | 101619 | 101619 | Label on the accent fill (primary CTA) | DARK in BOTH appearances, deliberately. colorAccent inverts light-to-dark, so a label following the appearance measures 1.75:1 on the dark-mode amber — below AA for large text, on the purchase button. Added 2026-08-14 after computing the pair by hand. |
| colorSuccess | 2E7D32 | 66BB6A | System feedback ONLY (save confirmed, sync complete) — never a verdict | Deliberately excluded from the verdict language (see anti-pattern AP-01) |
| colorWarning | 9A6700 | E0B341 | Stale-data banner, partial-score badge, offline banner | Reserved for data-trust states only |
| colorTextPrimary | 101619 | F2F6F8 | Body text, headlines, all numeric readouts (.label) | Near-black/near-white; maximum legibility for numbers read in low light |
| colorTextSecondary | 5A6B73 | 9AA9B2 | Units, datums, timestamps, captions (.secondaryLabel) | Cool-neutral grey; every number's unit sits here, one tier down |
| colorBorder | DDE4E8 | 273239 | Tier 1 hairline, dividers, input borders | The hairline IS the Tier 1 separator — Tier 1 never gets a shadow (AP-02) |
| colorSkeleton | E9EEF1 | 1D262D | SkeletonView shimmer base (tide-baseline skeleton) | One step off colorSurface so the skeleton reads as "not yet data" |
| colorOverlay | 000000, opacity 0.4 | 000000, opacity 0.6 | Sheet scrim | — |

> Once filled in, this section is the single source of truth for generating AppColors.swift. Each token = 1 Color Set in Assets.xcassets/Colors/.
>
> Contrast verification (calculated, to be re-verified with Xcode Accessibility Inspector at Phase 1 exit): colorTextPrimary/colorBackground Light ≈ 16.9:1, Dark ≈ 16.2:1. colorTextSecondary/colorBackground Light ≈ 5.1:1, Dark ≈ 8.4:1. colorAccent Light on colorBackground ≈ 4.6:1 — accent is used as a **fill** with colorTextPrimary(Dark) on top, not as body text; the 4.6:1 figure applies only to the "GO" label rendered in accent on Tier 1 in Light Mode.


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
| `TideCurveCanvas` | `View` | `scrubOffset: CGFloat?`, `bandFillFraction: Double` | `.accessibilityRepresentation` exposes an `AccessibilityChartDescriptor` so the curve is navigable with the VoiceOver Audio Graph rotor; the raw curve is not a static image |
| `TideSkeletonView` | `View` | `phase: CGFloat` (0→1) | `isAccessibilityElement = false` (decorative). Flat baseline stroke that resolves into the curve — never a spinner (H-07) |
| `PartialBadge` | `View` | `confidence: WindowConfidence` | label = "Tide only, no wind data" / "Data from [time]"; trait = `.staticText`; `colorWarning` outline, `.caption` |
| `StationChip` | `View` | `isStale: Bool` | label = "Station [name], [id], [distance]"; hint = "Double-tap for datum and source"; trait = `.button` |
| `MeasurementText` | `View` | `value: Double`, `unit: Unit`, `datum: String?`, `observedAt: Date?` | **Enforces AP-05.** Renders value with `.monospacedDigit()`, unit in `.footnote` `colorTextSecondary`, and combines value + unit + datum + timestamp into one accessibility element. No other component may render a bare numeral |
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

