# PHASE_3: Architecture Setup (UPGRADED v4.3)
> Slice of `docs/BUILD_WORKFLOW.md` (v25.2 Workflow Slicing) — `/go` reads ONLY this file
> for the current phase. Index + the rule for which slice to load: `docs/BUILD_WORKFLOW.md`.

---

## PHASE_3
**gates:** FW-4 (force-unwrap ban), FW-8 (architecture), FW-17 (project manifest) — `bash scripts/gate-run.sh --phase 3`: Architecture Setup (UPGRADED v4.3)
**skills_needed:**
- `skills/core/swift-architecture/SKILL.md`
- `skills/ui/swiftui-design-principles/SKILL.md`
- `skills/advanced/figma-to-swiftui/SKILL.md` (if Figma available)
- `skills/advanced/swift-security-expert/SKILL.md` (TASK_3.6)

---

### TASK_3.1: design-architecture (UPGRADED)
**type:** prompt_execute
**action:**
```
Read PROJECT_CONTEXT.md and skills/core/swift-architecture/SKILL.md.

Design MVVM + Clean Architecture with MANDATORY Protocol-Oriented Design:

REQUIRED LAYERS:
  Domain Layer:
    - Entities (pure Swift structs — zero framework imports)
    - Repository Protocols (interfaces ONLY — no implementations here)
    - Use Case Protocols

  Data Layer:
    - Repository Implementations (SwiftData / URLSession / Keychain)
    - Mock Repositories (one per protocol — created alongside impl)
    - DTOs + Mappers

  Presentation Layer:
    - @Observable @MainActor ViewModels (zero SwiftUI imports)
    - SwiftUI Views (body < 150 lines, extract aggressively)

  Infrastructure Layer:
    - AppDependencies (DI container)
    - AppRoute enum (ALL navigation destinations — no string literals)
    - AppError enum (ALL domain errors — no generic Error)
    - AppState (@Observable, @MainActor, app-wide state)

REQUIRED SHARED COMPONENTS (plan them now, create in TASK_3.4):
  - ViewState<T: Equatable> generic enum
  - SkeletonView (shimmer)
  - EmptyStateView (illustration + headline + CTA)
  - ErrorStateView (error message + retry)
  - PrimaryButtonStyle, SecondaryButtonStyle, DestructiveButtonStyle
  - AppMotion / AppSpring / AppDuration (generated — `scripts/gen-motion-tokens.sh`)
  - HapticFeedback utility
  - KeychainManager (TASK_3.6)
  - AppLogger (TASK_3.6)

Write plan to CHECKPOINT.md under "Architecture Plan v4.3".
DO NOT create any files at this step.
```

---

### TASK_3.2: create-folder-structure (UPGRADED v4.3)
**type:** file_create_loop
**skill:** `skills/core/swift-architecture/SKILL.md`
**action:**
```
Create this exact folder structure — v4.3 adds UI/Components, Core/Security:

[AppName]/
├── App/
│   ├── [AppName]App.swift
│   ├── AppDependencies.swift          ← DI container
│   ├── AppRouter.swift                ← AppRoute enum + NavigationStack
│   └── AppState.swift                 ← @Observable global state
├── Domain/
│   ├── Entities/                      ← Pure Swift structs/classes
│   ├── Repositories/                  ← Protocols ONLY (no implementations)
│   └── UseCases/                      ← Use Case Protocols
├── Data/
│   ├── Repositories/                  ← Implementations + Mocks (side by side)
│   ├── Persistence/                   ← SwiftData models + AppDatabase
│   └── Network/                       ← URLSession + APIEndpoint enum
├── Features/
│   └── [FeatureName]/
│       ├── [Feature]ViewModel.swift
│       ├── [Feature]View.swift
│       └── Tests/
├── UI/
│   ├── Theme/
│   │   ├── AppColors.swift
│   │   ├── AppFonts.swift
│   │   ├── AppTheme.swift
│   │   └── AppMotion.swift            ← GENERATED from the PRD (v26.1)
│   ├── Components/
│   │   ├── Buttons/                   ← NEW v4.3
│   │   │   ├── PrimaryButtonStyle.swift
│   │   │   ├── SecondaryButtonStyle.swift
│   │   │   └── DestructiveButtonStyle.swift
│   │   ├── Cards/                     ← NEW v4.3
│   │   ├── States/                    ← NEW v4.3
│   │   │   ├── SkeletonView.swift
│   │   │   ├── EmptyStateView.swift
│   │   │   └── ErrorStateView.swift
│   │   └── Feedback/
│   │       └── HapticFeedback.swift   ← NEW v4.3
│   └── Modifiers/                     ← NEW v4.3
├── Core/
│   ├── Error/
│   │   └── AppError.swift
│   ├── State/
│   │   └── ViewState.swift
│   ├── Extensions/
│   ├── Security/                      ← NEW v4.3
│   │   ├── KeychainManager.swift
│   │   └── AppLogger.swift
│   └── Utilities/
└── Resources/
    ├── Localizable.strings            ← ALL user-facing strings go here
    └── Assets.xcassets
```
CHECKPOINT once when the whole tree exists — NOT per folder.
(v25.2: this said "CHECKPOINT after EVERY folder/file" for a ~40-node tree.
Each cycle rewrites CHECKPOINT.md + PROGRESS.md, runs git add/commit and
fires the pre-commit hook. An empty directory tree is not a state worth 40
restore points; it is one atomic scaffold step.)
```

---

### TASK_3.3: create-app-entry (same as v4.2 · +`-screen` route v26.1)
**files:**
  - `[AppName]/App/[AppName]App.swift`
  - `[AppName]/App/AppDependencies.swift`
  - `[AppName]/App/AppRouter.swift` — AppRoute enum + NavigationStack

**GATE (v26.1, F-02):** `[AppName]App.swift` MUST honour a `-screen <AppRoute.rawValue>`
launch argument in DEBUG builds and open that route as the root. `scripts/ui-visual-capture.sh`
passes it via `xcrun simctl launch`; without it the script can install and launch the app but
cannot address a specific screen, and FW-16 / FW-18 / FW-19 score the launch screen.

```swift
#if DEBUG
extension AppRoute {
    /// Set by scripts/ui-visual-capture.sh so a gate can address one screen
    /// from outside the process. Release builds ignore it entirely.
    static var launchArgumentRoute: AppRoute? {
        let args = CommandLine.arguments
        guard let i = args.firstIndex(of: "-screen"), i + 1 < args.count else { return nil }
        return AppRoute(rawValue: args[i + 1])
    }
}
#endif
```

Then in the `WindowGroup` body: if `AppRoute.launchArgumentRoute` is non-nil, push it onto the
`NavigationStack` path (or use it as the root) instead of the normal start destination. An
unrecognised value must **crash or render an obvious error screen** — never fall through to the
default screen, because a silent fall-through is indistinguishable to the gate from success.

> **Why this is a gate and not a nicety.** FW-16 is the evidence layer under FW-18 (aesthetic
> verdict) and FW-19 (visual language). Until v26.1 `ui-visual-capture.sh` never installed or
> launched anything — it screenshotted whatever the simulator already had on screen and printed
> `✅ 4 captures`. Verified on a real host: asking for `ProfileScreen` produced four PNGs of
> Apple's Settings app. Three gates were scoring the wrong pixels and reporting PASS.

---

### TASK_3.4: create-design-system (UPGRADED — animation + components)
**type:** file_create
**skill:** `skills/ui/swiftui-design-principles/SKILL.md`
**reads (v25.0, FIRST):** `.claude/context/design-direction.md` →
  the "Consequence for AppFonts.swift / AppTheme.swift" block written by
  TASK_2.5.2. Generate the tokens IT specifies (density-derived rowHeight and
  sectionGap, any custom type token, the single-accent constraint), not the
  generic defaults below. The defaults are the fallback for when no direction
  exists — which, post-FW-GATE-15, should never happen.
**files:**
  - `[AppName]/UI/Theme/AppColors.swift` — colors with Dark Mode adaptive
  - `[AppName]/UI/Theme/AppFonts.swift` — typography scale (Dynamic Type)
  - `[AppName]/UI/Theme/AppTheme.swift` — spacing, radius, shadow tokens
  - `[AppName]/UI/Theme/AppMotion.swift` — **GENERATED, not authored.** Run
    `bash scripts/gen-motion-tokens.sh --prd <PRD.md> --out [AppName]/UI/Theme/AppMotion.swift`
  - `[AppName]/UI/Components/Buttons/PrimaryButtonStyle.swift` — spring + haptic
  - `[AppName]/UI/Components/Buttons/SecondaryButtonStyle.swift`
  - `[AppName]/UI/Components/Buttons/DestructiveButtonStyle.swift`
  - `[AppName]/UI/Components/States/SkeletonView.swift` — shimmer effect
  - `[AppName]/UI/Components/States/EmptyStateView.swift` — illustration + CTA
  - `[AppName]/UI/Components/States/ErrorStateView.swift` — error + retry
  - `[AppName]/UI/Components/Feedback/HapticFeedback.swift`

**action for AppMotion.swift — RUN THE GENERATOR, do not write Swift:**
```bash
bash scripts/gen-motion-tokens.sh --prd <PRD.md> --out [AppName]/UI/Theme/AppMotion.swift
```
Exit codes: 0 written · 1 the PRD has no Motion Language System tables (fix the
PRD, do not hand-write the file) · 78 no PRD found. Then verify:
```bash
bash scripts/gen-motion-tokens.sh --prd <PRD.md> --check [AppName]/UI/Theme/AppMotion.swift
```

> **v26.1 (F-05).** This task used to say "create spring presets: buttonPress,
> cardTap, toggle, appear, dismiss, modalSlide, success, errorShake" and
> "duration tokens: micro(0.15s), short(0.25s), medium(0.35s), long(0.5s)".
> Neither list came from anywhere. The spring names matched
> `ui/emotion-design/SKILL.md`'s hand-written enum, four of whose five
> PRD-mappable values **contradicted the PRD**; the four durations matched
> nothing at all — not the skill, not the PRD's
> `instant/fast/standard/deliberate/skeleton`. PRD rule H-01 says AppMotion.swift
> is the single source of truth and must not be edited manually, so every one of
> those hand-written numbers was an unauthorised fork of a contract document.
> The tokens are derived; deriving them by hand is how they drifted.

What the generator produces, and therefore the only motion vocabulary Phase 3–6
may reference:
```
AppSpring    navigation card button list modal success
AppDuration  instant fast standard deliberate skeleton   (TimeInterval)
AppMotion    screenEnter screenExit listItemAppear buttonPress successBounce
             skeletonShimmer errorShake confettiBurst
             staggerInterval / staggerCap        (H-05 stagger + hard cap)
             respecting(_:reduceMotion:)         (H-04 reduce-motion collapse)
```
H-04: every View using a spring reads `@Environment(\.accessibilityReduceMotion)`
and passes it to `AppMotion.respecting(_:reduceMotion:)`. Never read
`UIAccessibility.isReduceMotionEnabled` — SwiftUI does not observe that UIKit
global, so the View will not re-render when the user changes the setting.

**action for PrimaryButtonStyle.swift:**
```
Spring scale on press: 0.97x with AppMotion.respecting(AppMotion.buttonPress,
  reduceMotion:) — reduceMotion is a `var` on the style, passed in by the View
Loading state: ProgressView().tint(.white) overlay
Haptic: HapticFeedback.impact(.light) on press via onChange(of: configuration.isPressed)
```

**action for SkeletonView.swift:**
```
Animate LinearGradient phase from 0.0 to 1.3 with AppMotion.skeletonShimmer
  (PRD AppDuration.skeleton = 1.60s, linear, repeatForever — NOT 1.2s; v26.1 F-05)
Support: text lines (width/height), circles, rectangles
Used via: SkeletonView(cornerRadius: 8).frame(height: 20)
```

**action for EmptyStateView.swift:**
```
Params: symbol(String), headline(String), body(String?), ctaTitle(String?), ctaAction(()->Void)?
Appear: scaleEffect(0.85→1.0) + opacity(0→1) with AppMotion.screenEnter,
  wrapped in AppMotion.respecting(_:reduceMotion:)
```

**checkpoint_after:** task
**git_commit_after:** task
> v25.2: was `each_file` — 11 theme files meant 11 checkpoint+commit cycles.
> The design system is one coherent unit: AppTheme's spacing tokens and
> PrimaryButtonStyle's press animation are not independently useful, and a
> restore point between them is not a state you would ever want to return to.
> One commit, message "Phase 3: design system (11 files)".

---

### TASK_3.5: create-domain-layer (UPGRADED v4.3)
**type:** file_create
**files:**
  - `[AppName]/Core/Error/AppError.swift` — exhaustive typed error enum
  - `[AppName]/Core/State/ViewState.swift` — generic ViewState<T: Equatable>
  - `[AppName]/App/AppRouter.swift` — AppRoute enum (all routes from PRD)
  - `[AppName]/Domain/Repositories/[Name]Repository.swift` — per entity

**action for AppError.swift:**
```swift
// Build from PRD Error Taxonomy (Section 2D / Section 3)
// Include: networkUnavailable, requestTimeout, serverError(Int),
//          notFound, unauthorized, validationFailed(field:reason:), unknown(String)
// PLUS all domain-specific ERR-* codes from PRD
// Conform: LocalizedError, Equatable
// Add: isRetryable: Bool, init(from error: Error)
// errorDescription: use String(localized:) — NEVER hardcoded English
```

---

### TASK_3.6: create-security-layer (NEW v4.3 — run BEFORE any feature)
**type:** file_create
**skill:** `skills/advanced/swift-security-expert/SKILL.md`
**files:**
  - `[AppName]/Core/Security/KeychainManager.swift`
  - `[AppName]/Core/Security/AppLogger.swift`
  - `[AppName]/Data/Network/NetworkMonitor.swift` (if app needs network)

**action:**
```
Read skills/advanced/swift-security-expert/SKILL.md COMPLETELY before writing any code.

KeychainManager:
  - KeychainKey enum with all sensitive data keys (NOT raw strings)
  - save(_:for:) throws
  - load(for:) throws -> String
  - delete(for:) — silent, no throw
  - clearAll(keys:) — called on logout
  - Default accessibility: kSecAttrAccessibleWhenUnlockedThisDeviceOnly

AppLogger:
  - Logger instances per category: auth, network, data, ui
  - All PII fields (userId, email, token, deviceId) MUST use privacy: .private
  - NEVER .public for sensitive data
  - NEVER use print() — use AppLogger categories instead

NetworkMonitor (if needed):
  - @Observable wrapping NWPathMonitor
  - isConnected: Bool, connectionType: ConnectionType enum
  - Start monitor in init(), stop in deinit()
```
**checkpoint_after:** each_file
**git_commit_after:** each_file

---

### TASK_3.7: create-string-catalog (NEW v4.4)
**type:** file_create
**action:**
```
Create Resources/Localizable.xcstrings (String Catalog, NOT Localizable.strings).
Xcode 15+ only — provides automatic missing-key detection and coverage stats.

Key naming: [feature].[element].[type]
  "home.welcome.title"             → screen title
  "common.save.button"             → "Save"
  "common.cancel.button"           → "Cancel"
  "common.retry.button"            → "Try Again"
  "error.network.unavailable"      → from AppError.errorDescription
  "error.not_found"                → from AppError.errorDescription
  "error.unauthorized"             → from AppError.errorDescription
  "error.recovery.try_again"       → from AppError.recoverySuggestion
  "error.recovery.check_connection"→ from AppError.recoverySuggestion
  "error.recovery.login_again"     → from AppError.recoverySuggestion
  "[feature].empty.headline"       → per-screen empty state headline
  "[feature].empty.body"           → per-screen empty state body
  "[feature].empty.cta"            → per-screen empty state CTA

Add ALL keys referenced in AppError.errorDescription/recoverySuggestion first.
Remaining feature keys are added per-screen in Phase 4.

MANDATE: Zero NSLocalizedString() anywhere. All String(localized:) calls must
have a matching key in this catalog. Xcode warns on missing keys → target 0.
```
**checkpoint_after:** file
**git_commit_after:** "Phase 3: Localizable.xcstrings"

---

### TASK_3.8: build-verify-phase3
**type:** build_check
```bash
xcodebuild build \
  -scheme [AppName] \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  | xcpretty
```
**on_success:** update PROGRESS Phase 3 → DONE, move to Phase 4
**on_failure:** /debug, fix, retry

---
