# BUILD_WORKFLOW — iOS Project Phase Spec v25.1
# UPGRADED: Reusability · Emotion UI · Performance · Security · Memory · Battery
# Replace: docs/BUILD_WORKFLOW.md in your ios-framework project

---

## HOW /go READS THIS FILE

```
/go algorithm:
  1. Read PROGRESS.md → find first row with STATUS=IN_PROGRESS or PENDING
  2. Find the corresponding PHASE in this file → get task list
  3. For Phase 4+: get task list from PROGRESS.md (populated by /init-prd)
  4. Execute task → update PROGRESS.md + CHECKPOINT.md + git commit
  5. Loop back to step 1
  6. Stop if: MANUAL_GATE | BUILD_ERROR | ALL_DONE
```

---

## PHASE_1: Discovery & Prerequisites
> **NEW in v25.1.** This phase had NO task list in any version up to v24.14,
> despite `/go`'s algorithm above requiring one ("Find the corresponding PHASE
> in this file → get task list"). `CLAUDE.md` defined completion *criteria* for
> Phases 1–2 but never *what to do*, so `/go` improvised through the two phases
> that set up the entire build. PHASE_5 was missing for the same reason.

**skills_needed:** none (environment work)
**gate:** all prerequisites green

### TASK_1.1: check-prerequisites
**type:** command
**action:**
```bash
bash scripts/check-prerequisites.sh
```
Verifies: Xcode + version, xcodebuild, git, swiftlint, xcpretty, xcodegen,
and a bootable simulator matching `DESTINATION`. Any missing tool is reported
as INCONCLUSIVE, not skipped.
**blocking:** yes — do not proceed on a missing toolchain.

### TASK_1.2: confirm-prd-and-contract
**type:** prompt_execute
**action:**
```
1. Confirm the PRD path with the user. Do not guess.
2. bash scripts/prd-contract-check.sh <prd>
3. Report: how many content blocks resolved, and any the PRD is missing.
   If blocks are unresolved, ask the user rather than proceeding — a slice
   built from a guessed section is worse than no slice.
```

### TASK_1.3: capture-project-identity
**type:** prompt_execute
**action:**
```
Ask the user (do NOT invent these — they are baked into the project file and
are painful to change later):
  - App name + bundle identifier
  - iOS deployment target  (>= 26 unlocks skills/ui/swiftui-liquid-glass)
  - Team ID (or "none" for simulator-only work)
  - Swift language mode    (default: 6 — see TASK_2.3)
Write them to PROJECT_CONTEXT.md. These become project.yml in TASK_2.2.
```
**checkpoint_after:** task
**git_commit_after:** phase

---

## PHASE_2: Project Scaffold (XcodeGen)
> **NEW in v25.1.** Up to v24.14, `grep -rn "xcodeproj|pbxproj|XcodeGen|Tuist"`
> across `docs/`, `.claude/commands/` and `scripts/bootstrap.sh` returned **zero
> hits** — nothing in the framework created or maintained an Xcode project. For
> an autonomous loop that generates dozens of Swift files across ten phases,
> adding those files to the build target is the single most mechanically
> fragile operation, and it had no strategy. The usual symptom: GATE 1 fails
> with "cannot find type in scope" on a file that exists on disk but was never
> added to the target, and the loop has no instruction for what to do.

**skills_needed:** none
**gate:** FW-GATE-1 (compiles) + FW-GATE-17 (project.yml ↔ disk in sync)

### TASK_2.1: choose-project-generator
**type:** prompt_execute
**action:**
```
Default: XcodeGen. Rationale — one declarative project.yml, sources declared
by DIRECTORY not by file, so a newly written Swift file joins the target with
no project-file edit at all. That property is what makes an autonomous file-
generating loop viable; it removes the entire "file on disk but not in target"
failure class.

Tuist is the supported alternative when you need multi-module graphs, cached
binary dependencies, or shared config across several apps. It is heavier
(a Swift manifest, its own toolchain) and slower to bootstrap.

Committing a hand-managed .xcodeproj is the third option and the one to avoid:
it puts a binary-ish, merge-hostile file in the loop's write path.

Record the choice in PROJECT_CONTEXT.md. If Tuist: see docs/XCODE_PROJECT.md
for the Project.swift equivalent of everything below.
```

### TASK_2.2: generate-project-yml
**type:** file_create
**path:** `project.yml`
**action:**
```
Copy .claude/templates/project.yml.template, substituting the identity values
captured in TASK_1.3. Then:

  brew install xcodegen      # if absent
  xcodegen generate

Verify: the .xcodeproj now exists and `xcodebuild -list` shows the scheme.
```
**blocking:** yes

### TASK_2.3: enable-strict-concurrency
**type:** prompt_execute
**action:**
```
Set in project.yml settings (already present in the template):
  SWIFT_VERSION: 6.0
  SWIFT_STRICT_CONCURRENCY: complete
  SWIFT_UPCOMING_FEATURE_*: as listed in the template

v25.1: prior versions gated Swift 6 data-race safety behind FW-GATE-9, which
ran `swift build -Xswiftc -strict-concurrency=complete`. That command needs a
Package.swift; this framework builds an .xcodeproj and never creates one, so
GATE 9 could not run — and it was additionally conditioned on a `--swift6`
flag that appears nowhere else in the repo. Strict concurrency is now a BUILD
SETTING, verified by FW-GATE-1's xcodebuild on every task. Not opt-in.

Expect real errors on first enable. They are genuine data races. Fix them with
@MainActor isolation and Sendable conformance — do NOT silence them with
@unchecked Sendable or @preconcurrency import.
```

### TASK_2.4: git-init-and-ignore
**type:** command
**action:**
```bash
git init 2>/dev/null || true
# .gitignore must ignore the GENERATED project when using XcodeGen:
#   *.xcodeproj/   ← generated from project.yml, never hand-edited
bash scripts/bootstrap.sh
```

### TASK_2.5: verify-empty-app-builds
**type:** command
**action:**
```bash
set -o pipefail
xcodebuild build -scheme "$SCHEME" -destination "$DESTINATION" \
  CODE_SIGNING_ALLOWED=NO | xcpretty
```
**blocking:** yes — an empty app that does not compile means the scaffold is
wrong, and every later phase inherits the fault.
**checkpoint_after:** task
**git_commit_after:** phase

---

## PHASE_2.5: Design Direction (NEW v25.0 — BLOCKING, runs before Phase 3)
**skills_needed:**
- `skills/ui/design-direction/SKILL.md`

**gate:** FW-GATE-15 (= PRD-G-14 "Premium Aesthetic Direction Locked")

### TASK_2.5.1: design-direction
**type:** prompt_execute
**command:** `/design-direction`
**produces:** `.claude/context/design-direction.md`
**action:**
```
Read skills/ui/design-direction/SKILL.md and follow all 7 steps.

This phase exists because the framework had no artifact between a token dump
(design-system.md: hex values, springs, a component table) and Swift code.
Every decision the PRD didn't answer therefore resolved to the nearest
checklist item, and output converged on one generic shape.

MANDATORY research (new in v25.0 — WebFetch/WebSearch are now permitted):
  - WebFetch >=3 applicable Apple HIG pages; take the RULE, not the summary
  - >=3 shipping reference apps, each with the SPECIFIC device borrowed
  - >=1 explicitly rejected approach, with reason
  - a density decision (compact/comfortable/spacious) — the highest-leverage
    aesthetic choice in an iOS app and the one PRDs never specify
  - exactly ONE signature moment
  - >=5 anti-patterns that do not merely restate an existing gate

VERIFY: bash scripts/design-direction-check.sh   → must exit 0
```
**blocking:** TASK_3.1 must not start until this passes.
**checkpoint_after:** task
**git_commit_after:** task

---

### TASK_2.5.2: propagate-direction-to-design-system
**type:** prompt_execute
**action:**
```
Translate the direction into concrete instructions for TASK_3.4:
  - AppFonts.swift  → which tokens (e.g. .amount = .body + monospacedDigit)
  - AppTheme.swift  → rowHeight / sectionGap from the density decision
  - AppColors.swift → single-accent constraint if the direction imposes one
  - GATE 8 exception list → any deliberately single-use signature component

Write these into design-direction.md under "Consequence for AppFonts.swift /
AppTheme.swift". TASK_3.4 reads them. Without this step the direction stays a
document nobody acts on.
```

---

## PHASE_3: Architecture Setup (UPGRADED v4.3)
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
  - AppAnimation enum (spring presets + duration tokens)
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
│   │   └── AppAnimations.swift        ← NEW v4.3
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

### TASK_3.3: create-app-entry (same as v4.2)
**files:**
  - `[AppName]/App/[AppName]App.swift`
  - `[AppName]/App/AppDependencies.swift`
  - `[AppName]/App/AppRouter.swift` — AppRoute enum + NavigationStack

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
  - `[AppName]/UI/Theme/AppAnimations.swift` — spring presets, duration tokens
  - `[AppName]/UI/Components/Buttons/PrimaryButtonStyle.swift` — spring + haptic
  - `[AppName]/UI/Components/Buttons/SecondaryButtonStyle.swift`
  - `[AppName]/UI/Components/Buttons/DestructiveButtonStyle.swift`
  - `[AppName]/UI/Components/States/SkeletonView.swift` — shimmer effect
  - `[AppName]/UI/Components/States/EmptyStateView.swift` — illustration + CTA
  - `[AppName]/UI/Components/States/ErrorStateView.swift` — error + retry
  - `[AppName]/UI/Components/Feedback/HapticFeedback.swift`

**action for AppAnimations.swift:**
```
Create spring presets: buttonPress, cardTap, toggle, appear, dismiss, modalSlide, success, errorShake
Create duration tokens enum: micro(0.15s), short(0.25s), medium(0.35s), long(0.5s)
Create press() wrapper that returns .linear(0.1) when isReduceMotionEnabled
ALL animations MUST go through AppAnimation — zero hardcoded duration numbers in View files
```

**action for PrimaryButtonStyle.swift:**
```
Spring scale on press: 0.97x with AppAnimation.buttonPress
Loading state: ProgressView().tint(.white) overlay
Haptic: HapticFeedback.impact(.light) on press via onChange(of: configuration.isPressed)
```

**action for SkeletonView.swift:**
```
Animate LinearGradient phase from 0.0 to 1.3 over 1.2s, repeatForever
Support: text lines (width/height), circles, rectangles
Used via: SkeletonView(cornerRadius: 8).frame(height: 20)
```

**action for EmptyStateView.swift:**
```
Params: symbol(String), headline(String), body(String?), ctaTitle(String?), ctaAction(()->Void)?
Appear: scaleEffect(0.85→1.0) + opacity(0→1) with AppAnimation.appear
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

## PHASE_4: Feature Implementation (UPGRADED v4.3)
**auto:** true
**note:** Tasks populated from PRD milestones by /init-prd

### TASK TEMPLATE — FEATURE ALGORITHM v4.3:

```
0. Read `.claude/context/design-direction.md` FIRST — visual thesis, anti-patterns,
   the single signature moment, density decision, GATE 8 exception list.
   If it does not exist: STOP. Run /design-direction. FW-GATE-15 is blocking.

   ⚠️ v25.2 — WHY THIS LINE EXISTS, AND WHY ITS ABSENCE WAS THE ROOT CAUSE
   Until v25.2 this list started at line 1 below. Phase 4 is where every
   screen in the app gets written, and it was the ONE phase that never read
   the direction: `grep -n "design-direction" docs/BUILD_WORKFLOW.md` hit
   Phase 2.5, Phase 3 (TASK_3.4), Phase 5 and Phase 6 — and skipped Phase 4
   entirely. So every View was authored against a token table plus a
   checklist, and Phase 6 then tried to retrofit character onto finished
   screens.
   The instruction did exist — `.claude/rules/feature-algorithm.md` PRE-STEP
   and PRE-STEP-B say exactly this, and say it well. But that file is
   `paths:`-scoped to `**/Features/**/*.swift`, and path-scoped rules are
   injected when Claude READS a matching file, not when it WRITES one
   (anthropics/claude-code#23478). Phase 4 writes those files. The fix lived
   in the file least likely to load at the moment it was needed, and the file
   /go actually reads did not have it.
   The framework already knew the consequence: `docs/WORKING-EFFICIENTLY.md`
   lists "Phase 2.5 design-direction.md exists — otherwise each agent invents
   its own visual language, which is precisely the failure v25.0 was built to
   prevent" as a precondition on the `feature-fanout` preset. That guard was
   attached to the parallel Phase 4 path (never reachable from /go) and absent
   from the sequential one (the only path that ever runs).

1. Read `.claude/context/domain-model.md` → Domain Rules for this feature
2. Read this feature's `.claude/context/features/[slug].md` → Acceptance Criteria (Given/When/Then)
3. Read `.claude/context/design-system.md` → Animation Contract for this feature's screens (PRD §13)
4. Read `.claude/context/nfr-security.md` → Security Contract for this feature (PRD §14)
5. Check `.claude/context/design-system.md` → any reusable components to use/create (PRD §12)
   (v24.13: this template used to say "Read PRD Section X" for lines 1-5 —
   the 3rd copy of a pattern already fixed in `.claude/rules/feature-algorithm.md`
   and `.claude/rules/architecture.md`; same fix applied here for consistency)

5b. DESIGN DECISIONS THIS FEATURE NEEDS (v25.2 — ported from
    `.claude/rules/feature-algorithm.md` PRE-STEP-B so it lands on the path
    /go actually takes):
    List every visual decision this feature requires that the PRD does NOT
    specify — empty-state illustration size, row density on this screen,
    whether the primary CTA is filled or tinted, whether this list gets a
    section header, what recedes when the hero is present.
    For each: resolve it from `design-direction.md`. If the direction does
    not cover it, decide, then append ONE line to that file's Decision Log
    (date · screen · decision · which section of the direction decided it).
    Do NOT resolve it silently against the nearest checklist item — that is
    the exact mechanism that produces uniform, characterless output.

6. Implement BOTTOM-UP:

   STEP 1: Domain Layer
     - Add Repository Protocol methods if missing
     - Verify AppError covers ALL error scenarios
     GATE: Zero concrete types in Domain/ folder
     CHECKPOINT + COMMIT

   STEP 2: Data Layer
     - Implement [Name]RepositoryImpl
     - Create Mock[Name]Repository ALONGSIDE (same PR)
     GATE: protocol method count == impl count == mock count
     CHECKPOINT + COMMIT

   STEP 3: ViewModel
     - @Observable @MainActor final class
     - state: ViewState<[DataType]> — MANDATORY
     - All async: Task { [weak self] in ... }
     - All errors: state = .error(AppError(from: error))
     - Inject repository via protocol: any [Name]Repository
     GATE: xcodebuild --enableThreadSanitizer → 0 warnings
     GATE: Zero SwiftUI/UIKit imports in ViewModel
     CHECKPOINT + COMMIT

   STEP 4: View
     - body < 150 lines — extract named subviews aggressively
     - Switch on ViewState<T>: skeleton / content / empty / error
     - ALL buttons: named ButtonStyle (PrimaryButtonStyle etc.)
     - ALL transitions: AppAnimation presets (no hardcoded .easeInOut)
     - ALL haptics: HapticFeedback utility (no inline UIImpactFeedbackGenerator)
     - ALL lists: stagger animation pattern
     - ALL strings: Localizable.strings (zero hardcoded English in View)
     - Accessibility: label + hint + value on every interactive element
     GATE: UI tests pass on iPhone SE + iPhone 16 Pro Max
     GATE FW-GATE-16 (v25.2 — the per-feature half, previously unreachable):
       bash scripts/ui-visual-capture.sh <Scheme> <ScreenName>
       → READ all four PNGs with the Read tool. Capturing is not verifying.
       → Score against `design-direction.md`: does the thesis read? does any
         listed anti-pattern appear? does density match what was decided?
       → A thesis/anti-pattern/density failure is a DESIGN failure. Fix it
         against the direction, not by satisfying a lint.
       → No simulator host: record "FW-GATE-16: DEFERRED (no simulator host)"
         in CHECKPOINT.md. Do NOT record PASSED. Different facts.
       WHY HERE: quality-gates.md titles this gate "Phase 4 per feature ·
       Phase 6 all screens", but until v25.2 no Phase 4 task invoked it — only
       TASK_6.7 did. Half the gate was shipped unreachable. Catching drift on
       screen 1 costs one fix; catching it at Phase 6 costs twenty.
     CHECKPOINT + COMMIT

   STEP 5: Tests
     - @Test for every Given/When/Then row in this feature's `.claude/context/features/[slug].md`
     - Include: happy path + empty + error + offline + reduced motion
     - Use Mock repositories (never real SwiftData in unit tests)
     GATE: Coverage ≥ target in `.claude/context/nfr-security.md`
     CHECKPOINT + COMMIT

7. Post-feature mini-check (run before marking DONE):
   □ Skeleton during loading looks like real content layout?
   □ Empty state has SF symbol + headline + CTA?
   □ Error state has message + retry button + .error haptic?
   □ All buttons scale on press with spring animation?
   □ List items stagger with 50ms delay?
   □ Key success actions fire .success haptic?
   □ Reduced motion (isReduceMotionEnabled) tested?
   □ No PII in AppLogger calls?
   □ Sensitive data uses Keychain (not UserDefaults)?
```

---

## PHASE_5: Integration & State Wiring
> **NEW in v25.1** — this phase had no task list in any prior version either.
> Phase 4 builds features in isolation; Phase 6 polishes screens. Nothing
> connected them, so cross-feature wiring (navigation graph, shared state,
> deep links, app lifecycle) was landing ad hoc inside feature tasks.

**skills_needed:**
- `skills/core/swift-architecture/SKILL.md`
- `skills/generators/deep-linking/SKILL.md`
- `skills/core/swift-concurrency/SKILL.md`

**gate:** FW-GATE-1, FW-GATE-8 (architecture compliance)

### TASK_5.1: navigation-graph
**type:** prompt_execute
**action:**
```
Read .claude/context/interaction.md + design-direction.md.
Wire every screen from the PRD's screen list into a single NavigationStack
path enum. One source of truth for routing; no View constructs its own
NavigationLink destination by hand.
Verify: every screen in the PRD is reachable from the root. List any orphans.
```

### TASK_5.2: shared-state-audit
**type:** prompt_execute
**action:**
```
Each feature built in Phase 4 owns its own state. Find every case where two
features read or write the same data and route it through a single
@Observable store injected via @Environment.
FORBIDDEN: a second source of truth for the same entity. That is the defect
that produces "the list didn't refresh after I edited the item".
```

### TASK_5.3: deep-links-and-lifecycle
**type:** prompt_execute
**action:**
```
- URL scheme / universal links → the TASK_5.1 path enum
- scenePhase handling: what must persist on .background
- cold-start restoration: does the app return to where the user left off?
Skill: skills/generators/deep-linking/SKILL.md
```

### TASK_5.4: concurrency-audit
**type:** prompt_execute
**action:**
```
With SWIFT_STRICT_CONCURRENCY=complete (TASK_2.3) the compiler is doing most
of this. Review what it cannot see:
- @MainActor correctness on ViewModels that touch UI state
- long-running work that should be nonisolated / on a background actor
- any @unchecked Sendable added under time pressure in Phase 4 — each one is
  an unproven claim; justify it in a comment or remove it
Skill: skills/quality/memory-concurrency-audit/SKILL.md
```
**checkpoint_after:** task
**git_commit_after:** task

---

## PHASE_6: UI Polish v4.3 (MASSIVELY UPGRADED · v25.0 adds divergence + visual QA)
**skills_needed:**
- `skills/ui/design-direction/SKILL.md`  ← v25.0: re-read the thesis BEFORE polishing;
   this phase is where direction gets quietly sanded off by consistency sweeps
- `skills/ui/5-steps/SKILL.md`
- `skills/ui/swiftui-design-principles/SKILL.md`
- `skills/ui/swiftui-view-refactor/SKILL.md`
- `skills/ui/critical-reasoning/SKILL.md`
- `skills/ui/writing-for-interfaces/SKILL.md`

---

### TASK_6.0: emotion-audit (NEW — run FIRST in Phase 6)
**type:** prompt_execute
**action:**
```
Read skills/ui/5-steps/SKILL.md and skills/ui/critical-reasoning/SKILL.md.

For EACH screen in the app, answer these 10 questions:

DELIGHT AUDIT:
  □ Q1: First impression — does the screen make the user want to stay?
        NO → add hero animation / gradient / visual hook on appear
  □ Q2: Every tap acknowledged within 100ms?
        NO → add scaleEffect press + HapticFeedback.impact(.light)
  □ Q3: Celebration moment for key achievements (save, complete, purchase)?
        NO → add success animation (checkmark bounce, confetti, glow)
  □ Q4: Every empty state tells a story and guides the user?
        NO → add EmptyStateView(symbol:headline:body:ctaTitle:ctaAction:)
  □ Q5: List items appear with stagger animation?
        NO → add opacity/offset stagger with AppAnimation.appear.delay(index*0.05)

INFORMATION ARCHITECTURE:
  □ Q6: Most important action is visually dominant?
        NO → audit button hierarchy (primary vs secondary vs ghost)
  □ Q7: All text readable at Dynamic Type Accessibility XXL?
        NO → fix font to .font(.body) not .font(.system(size:17))
  □ Q8: Navigation intuitive without tutorial?
        NO → add contextual hints or tooltips on first launch

POLISH:
  □ Q9: Loading states better than a spinner? (shimmer preferred)
        NO → replace every ProgressView with SkeletonView
  □ Q10: Transitions feel physically natural (spring not linear)?
         NO → replace .easeInOut with AppAnimation spring presets

Fix ALL issues. CHECKPOINT + COMMIT after each screen.
```

**v25.0 addition — Step B: DIVERGENCE (top 3 screens only)**
```
The 10 questions above are a floor sweep: fixed question, fixed remedy. They
raise a bad screen to adequate. They cannot raise an adequate screen to good,
because there is no step where an alternative is ever considered.

For the 3 highest-traffic screens ONLY (cost control — this is not free):

  1. Read .claude/context/design-direction.md
  2. Produce TWO alternative compositions of the screen. Not two colour
     schemes — two genuinely different answers to "what dominates, what
     recedes, what gets cut". At least one must remove something.
  3. Build both behind a #if DEBUG toggle or as two Previews.
  4. bash scripts/ui-visual-capture.sh <Scheme> <Screen>-alt-a
     bash scripts/ui-visual-capture.sh <Scheme> <Screen>-alt-b
  5. READ both sets of renders. Choose against the Visual Thesis and the
     Anti-Patterns — not against personal preference, and not by counting
     which one satisfies more checkboxes (they will tie).
  6. Delete the loser. Append to design-direction.md's Decision Log:
     date · screen · what won · what lost · which section of the direction
     decided it.

A build that never compares two options cannot be said to have chosen one.
```

---

### TASK_6.1: ui-consistency-audit (UPGRADED)
**type:** prompt_execute
**action:**
```
Read skills/ui/swiftui-design-principles/SKILL.md
Read skills/ui/swiftui-view-refactor/SKILL.md

Technical consistency sweep:
  □ Zero Color() literals (all use AppColors)
  □ Zero .font(.system(...)) (all use AppFonts)
  □ Zero hardcoded animation durations (all use AppAnimation presets)
  □ Zero hardcoded padding numbers (all use AppTheme.spacing tokens)
  □ Zero hardcoded corner radii (all use AppTheme.radius tokens)
  □ Zero AnyView wrappers
  □ Zero @StateObject / @ObservableObject
  □ Zero NavigationLink with string destinations (use AppRoute)
  □ Every List/ForEach has stable, unique ID

View refactor sweep:
  □ Any body > 150 lines → extract named subviews
  □ Any repeated UI (≥2 occurrences) → extract to Component
  □ Any inline button style → extract to ButtonStyle

Fix ALL. CHECKPOINT + COMMIT after each file.
```

---

### TASK_6.2: dark-mode-verify (same as v4.2)
**action:**
```
For each screen: all colors via AppColors (adaptive), no hardcoded hex
Check images/icons for dark mode variants in Assets.xcassets
Test in Simulator with Appearance Override: Dark
```

---

### TASK_6.3: accessibility-audit (same as v4.2 + reduced motion)
**skill:** `skills/quality/ios-accessibility/SKILL.md`
**action:**
```
Read skills/quality/ios-accessibility/SKILL.md
VoiceOver: labels, hints, values, traits on every interactive element
Dynamic Type: test at Accessibility XXL — no text truncated, no overlap
Reduced Motion: UIAccessibility.isReduceMotionEnabled check on ALL animations
Minimum tap target: 44×44pt on every tappable element
Color contrast: 4.5:1 minimum for body text, 3:1 for large text
```

---

### TASK_6.4: writing-for-interfaces (NEW)
**skill:** `skills/ui/writing-for-interfaces/SKILL.md`
**action:**
```
Read skills/ui/writing-for-interfaces/SKILL.md

Audit every user-facing string:
  □ Button labels: verb-first ("Save Changes" not "Changes Save")
  □ Error messages: actionable ("Check your connection and try again")
  □ Empty states: motivational ("No tasks yet — add your first!")
  □ Confirmations: clear consequence ("Delete" not "OK" on destructive)
  □ Loading: informative ("Loading your profile...")
  □ Success: celebratory ("Saved!" "Done!" "All set!")

All strings → Localizable.strings
Zero hardcoded English strings anywhere in View files.
Fix ALL. CHECKPOINT + COMMIT.
```

---

### TASK_6.5: animation-polish (NEW)
**type:** prompt_execute
**action:**
```
Animation quality pass on ALL screens:

MICRO-INTERACTIONS:
  □ Every Button → scaleEffect(0.97) + AppAnimation.buttonPress + HapticFeedback.impact
  □ Every Toggle → spring state change animation
  □ Pull-to-refresh → verify natural feel

APPEAR ANIMATIONS:
  □ Every List → stagger opacity+offset with AppAnimation.appear.delay(index*0.05)
  □ Every Sheet/Modal → AppAnimation.modalSlide
  □ Every Screen appear → meaningful entry (not just snap in)

SUCCESS/ERROR FEEDBACK:
  □ Success action → scale bounce (1.0→1.15→1.0) + checkmark + .success haptic
  □ Error (form/input) → horizontal shake ±8pt × 3 cycles + .error haptic
  □ Warning → subtle pulse + .warning haptic

HERO TRANSITIONS (where applicable):
  □ List → Detail: matchedGeometryEffect on image/title

REDUCED MOTION:
  □ Every withAnimation wrapped with AppAnimation.press() or isReduceMotionEnabled check
  □ Reduced motion = opacity-only (no scale, no offset)

Fix ALL. CHECKPOINT + COMMIT after each screen.
```

---

### TASK_6.6: string-catalog-audit (NEW v4.4)
**type:** prompt_execute
**skill:** `skills/ui/writing-for-interfaces/SKILL.md`
**action:**
```
Read skills/ui/writing-for-interfaces/SKILL.md

VERIFY all String(localized:) keys have entries in Localizable.xcstrings:
  □ Build the app — Xcode shows ⚠️ for missing keys → must reach 0
  □ Zero NSLocalizedString() anywhere:
    grep -rn "NSLocalizedString" --include="*.swift" → must be empty
  □ Zero hardcoded English strings in View bodies:
    grep -rn '"[A-Z][a-z]' --include="*.swift" | grep -v "//\|xcconfig\|SKILL\|Test"
    → Review each match — move to xcstrings if user-facing

COPY AUDIT (per writing-for-interfaces SKILL.md):
  □ Button labels: verb-first ("Save Changes" not "Changes")
  □ Empty state headlines: motivational ("No workouts yet — start your first!")
  □ Error messages: actionable + kind ("Check your connection and try again")
  □ Destructive confirmations: clear consequence ("Delete Account" not "OK")
  □ Success moments: celebratory ("Saved!" "Done!" "All set!")
  □ Loading messages: informative ("Loading your profile...")
  □ Onboarding: benefit-led ("Track your progress" not "This app tracks progress")

Fix ALL copy issues. Update Localizable.xcstrings.
CHECKPOINT + COMMIT.
```

---

### TASK_6.7: visual-verification-sweep (NEW v25.0 — GATE UX-7 / FW-GATE-16)
**type:** prompt_execute
**action:**
```
Every audit in Phase 6 above reads source code. This one looks at pixels.

FOR EACH screen in the app:
  1. bash scripts/ui-visual-capture.sh <Scheme> <ScreenName>
     → 4 renders: Light/Dark x Default/AX5 Dynamic Type
  2. READ all four PNGs with the Read tool. Capturing is not verifying.
  3. Complete the 7-question verdict table in the generated MANIFEST.md,
     scored against .claude/context/design-direction.md
  4. Failures on Q1 (thesis), Q2 (anti-pattern) or Q4 (density) are DESIGN
     violations — fix them against the direction, not by satisfying a lint
  5. Once clean: bash scripts/ui-visual-capture.sh --baseline <ScreenName>

WHY THIS IS LAST IN PHASE 6, NOT FIRST:
  TASK_6.1's "extract any repeated UI to a Component" sweep is exactly the
  step that genericises a deliberately single-use signature component. Running
  visual verification AFTER it catches that regression. Check the GATE 8
  exception list in design-direction.md before accepting any Phase 6 refactor.

NO SIMULATOR HOST:
  Record "GATE UX-7: DEFERRED (no simulator host)" in CHECKPOINT.md.
  Do NOT record it as PASSED. Those are different facts.
```
**checkpoint_after:** each_screen
**git_commit_after:** each_screen

---

---

### TASK_6.8: ui-polish-pass (NEW v25.2 — FW-GATE-18, the only gate a screen can FAIL for being ugly)
**type:** subagent_dispatch
**agent:** `@ui-reviewer`
**gate:** FW-GATE-18 (Aesthetic Verdict) — see `.claude/rules/quality-gates.md`

**WHY THIS TASK EXISTS**
Every aesthetic check the framework had before v25.2 was either a grep or a
self-assessment:

| Check | What it actually does |
|---|---|
| FW-GATE-10 | greps 7 banned string literals |
| FW-GATE-11 | greps `.system(size:` / `Color(red:` — token compliance |
| FW-GATE-12 | tap-target dimensions |
| FW-GATE-13/14 | manual self-attestation into CHECKPOINT.md |
| FW-GATE-15 | checks the direction DOCUMENT, never the code |
| FW-GATE-16 / TASK_6.7 | reads renders — but the same context that wrote them |
| `/review` Layer 4 | 8 presence checks: is scaleEffect there? is the haptic there? |

Presence of a token is not quality. Every one of those is satisfiable by a
screen that is correct, accessible, instrumented, and indistinguishable —
which is `design-direction.md`'s own diagnosis of the failure mode. And
TASK_6.7 asks the author to grade its own homework, which is the one thing a
review must not be.

`@ui-reviewer` has existed for many versions, was given eyes in v25.0
(`ui-visual-capture.sh` + WebFetch), and **is invoked by nothing**: `grep -rn
"@ui-reviewer"` across `go.md` and this file returned zero hits before v25.2.
This task is the wiring.

**ACTION**
```
Dispatch @ui-reviewer as a SUBAGENT (separate context — it did not write this
code and cannot be anchored by having written it).

Scope: every screen in the app. Signature screens and the top 3 by traffic get
the full 4-render treatment; the rest get Light/Dark at default type.

The subagent is READ-ONLY BY CONSTRUCTION: its `tools:` are
Read, Grep, Glob, Bash, WebFetch — no Write, no Edit.
It returns a verdict; it does not change code and it does not touch
PROGRESS.md or CHECKPOINT.md.

⚠️ SINGLE-WRITER RULE (docs/WORKING-EFFICIENTLY.md §1): PROGRESS.md and
CHECKPOINT.md are the loop's program counter. Two writers corrupts it. The
MAIN LOOP parses the verdict below and writes the state. Never delegate that.

Expected return shape, per screen:
  SCREEN: [name]
  BASIS: [visual — N renders read | source-only — visual deferred]
  VERDICT: PASS | FAIL | INCONCLUSIVE
  THESIS:        [expressed / not — what reads wrong]
  ANTI-PATTERN:  [none / names the violated bullet verbatim]
  DENSITY:       [matches / measured Npt vs decided Npt]
  SIGNATURE:     [present and intact / genericised by TASK_6.1 / absent]
  FINDINGS:      [file:line → what to change, against which direction section]
```

**MAIN LOOP handling of the verdict**
```
PASS         → record in CHECKPOINT.md, continue.
FAIL         → for each finding, append a real task to PROGRESS.md
               (status ⏳ PENDING, Context column → context/design-direction.md),
               cite the violated direction bullet in the task name, then work
               them. Phase 7 does NOT start with an open FAIL.
INCONCLUSIVE → no simulator host, or no design-direction.md. Record the reason.
               Do NOT convert to PASS. That collapse is the exact bug class
               scripts/lib/gate-preflight.sh was built to retire.

Bound it with the existing counters (go.md 0.1d): MAX_GATE_RETRIES = 2 per
screen. A screen failing the aesthetic verdict a third time is a DIRECTION
problem, not a code problem — re-read design-direction.md and consider whether
the thesis itself is wrong before touching the View again.
```

**COST — read this before running it on 20 screens**
This is the most expensive task in the pipeline: a top-tier model reading 4
PNGs per screen, plus a rework loop. That is the intended trade. Control it by
scope (signature + top 3 get the full treatment), not by lowering the bar.
`@ui-reviewer` runs `effort: high` on purpose — a cheap aesthetic judgment is
worth approximately nothing.

**PREREQUISITE — untested path**
`ui-visual-capture.sh`'s `xcrun simctl` path has never been run on a real
macOS host (`docs/WORKING-EFFICIENTLY.md` §6 item 1). Verify it manually once
before trusting this gate. Until then it will honestly report INCONCLUSIVE,
which is the correct behaviour and not a pass.

**checkpoint_after:** each_screen
**git_commit_after:** each_screen (marker: `[gate-pass]` only on PASS)

---

## PHASE_7: Performance, Debug & Security v4.4
**skills_needed (READ BEFORE STARTING PHASE 7):**
- `skills/ui/swiftui-performance-audit/SKILL.md`
- `skills/advanced/swift-security-expert/SKILL.md`
- `skills/quality/perf-security-audit/SKILL.md` ← NEW: read at Phase 7 start

---

### TASK_7.0: audit-fanout (NEW v25.2 — run FIRST, replaces the sequential sweep)
**type:** subagent_dispatch
**preset:** `review-fanout` in `.claude/agent-teams/team-config.json`

```
Dispatch these THREE specialists IN PARALLEL as background subagents. They
read the same tree and write nothing, so there are no conflicts and no shared
state — this is the one shape of parallelism this framework's own guidance
endorses without caveat (docs/WORKING-EFFICIENTLY.md §1: "Parallelise reading.
Serialise writing." / "Four agents auditing the same codebase is free").

  @perf-auditor            → TASK_7.1, 7.4, 7.5 findings
  @security-reviewer       → TASK_7.3, 7.6 findings
  @accessibility-auditor   → re-verify Phase 6.3 against the finished tree

Each returns a P0/P1/P2 list with file:line. Nothing else comes back — a 40k
token audit happens in ITS context and returns ~500 tokens to yours. That
context firewall, not the wall-clock speedup, is the main win.

THEN: the MAIN LOOP triages the three lists and applies fixes sequentially.
Writes are serialised through one agent. Single-writer for PROGRESS.md and
CHECKPOINT.md, as always.

WHY THIS IS NEW: the presets, the role validation (gate-selfaudit.sh §6) and
the written guidance all existed. Nothing invoked them. `grep -rn
"review-fanout|@perf-auditor|@security-reviewer"` across go.md and this file
returned zero hits before v25.2 — the entire multi-agent layer was reachable
only by a human typing @name. v25.1 fixed the preset role names; this is the
last mile it left.

FALLBACK: if subagent dispatch is unavailable, run TASK_7.1-7.6 sequentially
as before. The tasks below are unchanged and remain the source of truth for
WHAT to check.
```
**checkpoint_after:** task

---

### TASK_7.1: performance-static-audit
**type:** prompt_execute
**skill:** `skills/ui/swiftui-performance-audit/SKILL.md`
**action:**
```
Read skills/ui/swiftui-performance-audit/SKILL.md

Static code checks:
  □ No heavy computation in View body (move to Task / .task modifier)
  □ All List images: .resizable().scaledToFill().frame(w,h) — fixed size
  □ LazyVStack/LazyHStack for all grids/lists with > 20 items
  □ SwiftData: #Predicate with indexed fields (not post-fetch filter)
  □ URLSession: URLCache configured with memoryCapacity + diskCapacity
  □ All Task objects stored in @State and cancelled onDisappear
  □ @Observable properties: only accessed properties trigger re-render
  □ Equatable on ViewState<T> working correctly

Fix all issues. CHECKPOINT + COMMIT.
```

---

### TASK_7.2: performance-runtime-checklist (NEW)
**type:** prompt_execute
**action:**
```
Provide Instruments checklist for developer to run manually:

1. TIME PROFILER — CPU hotspots:
   Profile Debug build on real device (not Simulator)
   Heavy call stack in body → move to background Task
   Main thread > 50% during scroll → identify and move off-thread

2. ALLOCATIONS — Memory:
   Run Leaks instrument
   Retain cycles in closures → add [weak self]
   Timer not invalidated → fix in deinit
   URLSession task leak → cancel in onDisappear
   Target: high-water mark < 150MB for typical app

3. CORE ANIMATION — Rendering:
   Simulator: Debug → Color Blended Layers
   Red = blended layers → add .drawingGroup() or .compositingGroup()
   Simulator: Debug → Color Off-screen Rendered
   Yellow = expensive shadow → use .shadow with shadowPath

4. ENERGY LOG — Battery:
   Instruments: Energy Log while using app for 5 minutes
   No unexpected background wakeups
   No GPS/Bluetooth active when not needed

Static checks Claude performs:
  □ URLCache has limits set
  □ NSCache has countLimit + totalCostLimit
  □ All Task stored + cancelled
  □ Images downsampled before display

Fix all static issues. Document Instruments checklist in BUILD_ERRORS.md.
```

---

### TASK_7.3: security-audit (NEW — MANDATORY before any release)
**type:** prompt_execute
**skill:** `skills/advanced/swift-security-expert/SKILL.md`
**action:**
```
Read skills/advanced/swift-security-expert/SKILL.md COMPLETELY first.
Read skills/advanced/swift-security-expert/references/credential-storage-patterns.md
Read skills/advanced/swift-security-expert/references/common-anti-patterns.md

SECURITY AUDIT CHECKLIST:

DATA STORAGE:
  □ ALL auth tokens → KeychainManager (kSecAttrAccessibleWhenUnlockedThisDeviceOnly)
  □ ALL user PII → SwiftData with @Attribute(.allowsCloudEncryption)
  □ ZERO sensitive data in UserDefaults
  □ ZERO sensitive data in NSCache (memory cache can be written to disk under pressure)
  □ ZERO secrets hardcoded in source: grep -rn "sk-\|api_key\|apiKey\s*=\s*\"" --include="*.swift"
  □ Keychain keys defined as enum cases (not raw strings anywhere)
  □ Keychain.clearAll() called on logout + account switch

NETWORK:
  □ ATS enabled — no NSAllowsArbitraryLoads: true in Info.plist
  □ Check NSExceptionDomains too (partial ATS bypass is equally dangerous):
    grep -A5 "NSExceptionDomains" */Info.plist — must be empty or justified
  □ All endpoints HTTPS only — grep URLComponents/URL(string:) for "http://"
  □ API keys from .xcconfig (not in Swift source — not even in Comments)
  □ Certificate pinning for payment / health / identity endpoints
  □ URLSession configuration:
    - Standard requests: URLSession.shared (uses system cache + cookies)
    - Privacy-sensitive (password reset, 2FA): URLSession(configuration: .ephemeral)
    - ⚠️ DO NOT use .ephemeral for general API calls — it disables caching entirely,
         wastes battery re-downloading cached responses, increases server load

INPUT VALIDATION:
  □ All user text inputs validated client-side (length, charset, format)
  □ URL schemes validated before openURL: allowedSchemes = ["https", "mailto"]
  □ Deep link parameters sanitized before routing
  □ Numeric inputs: min/max boundary enforced
  □ File uploads: MIME type + file extension validated (not just extension)

LOGGING:
  □ AppLogger used everywhere (no print() in production)
  □ All PII fields use .private: AppLogger.auth.info("\(email, privacy: .private)")
  □ Zero tokens/passwords/emails/deviceIds in any log output
  □ #if DEBUG guard on all debug-only log calls

CODE QUALITY:
  □ Zero force-unwrap on any network/Codable/external data path
  □ Codable: JSONDecoder uses .convertFromSnakeCase or custom keys — handles unknown fields
  □ Biometric: LAContext with .deviceOwnerAuthentication fallback + correct error handling
  □ SecRandomCopyBytes used for tokens/codes (not UUID() — UUID is not CSPRNG)

APP ATTEST (for payment / health / financial apps):
  □ DCAppAttestService.shared.isSupported checked at startup
  □ Attestation key generated and stored in Keychain on first launch
  □ Server validates attestation object before issuing sensitive API tokens
  □ DeviceCheck (DCDevice) used as fallback for pre-iOS 14 or unsupported devices

PRIVACY MANIFEST:
  □ PrivacyInfo.xcprivacy created in app target
  □ NSPrivacyAccessedAPITypes — every required reason code present:
      - NSPrivacyAccessedAPICategoryFileTimestamp (if using file dates)
      - NSPrivacyAccessedAPICategorySystemBootTime (if using uptime)
      - NSPrivacyAccessedAPICategoryDiskSpace (if checking free space)
      - NSPrivacyAccessedAPICategoryUserDefaults (if using UserDefaults)
  □ NSPrivacyCollectedDataTypes — accurate and minimal disclosure
  □ NSPrivacyTracking: false (unless using IDFA — must justify)
  □ Third-party SDKs: check each SDK's own PrivacyInfo.xcprivacy is present

Fix ALL issues. Document any accepted risk in docs/SECURITY_NOTES.md with justification.
CHECKPOINT + COMMIT after each fix category.
```

---

### TASK_7.4: battery-thermal-audit (NEW)
**type:** prompt_execute
**action:**
```
BATTERY & THERMAL EFFICIENCY CHECKLIST:

BACKGROUND WORK:
  □ Background sync via BGTaskScheduler (not Timer-based polling)
  □ Network requests batched (not N individual calls per data item)
  □ In-flight request deduplication — same URL + params → return existing Task
  □ Location: CLLocationManager.significantLocationChangeMonitoringAvailable
    unless real-time GPS explicitly required by feature

ANIMATIONS — battery killers if not cancelled:
  □ Every withAnimation(.repeatForever()) has corresponding .onDisappear cancel
  □ SkeletonView: phase = 0 in .onDisappear (verified pattern 8 in CLAUDE.md)
  □ All @State loadTask stored and cancelled in .onDisappear
  □ CAAnimation: removeOnCompletion = true on all layer animations

THERMAL MANAGEMENT (ProcessInfo):
  □ Register for thermal state changes in AppState:
    NotificationCenter.default.addObserver(
        forName: ProcessInfo.thermalStateDidChangeNotification,
        object: nil, queue: .main
    ) { _ in
        switch ProcessInfo.processInfo.thermalState {
        case .nominal, .fair: break  // full performance
        case .serious: reduceBackgroundWork()  // pause non-critical syncs
        case .critical: pauseAllNonEssential() // emergency throttle
        @unknown default: break
        }
    }
  □ Video encoding / heavy ML inference checks thermalState before starting

RENDERING:
  □ .drawingGroup() on complex composited card views (reduces GPU overdraw)
  □ Opaque background on all List rows (avoid transparency in scroll paths)
  □ Image formats: HEIF or WebP for photos in Assets.xcassets

NETWORK CACHING (save battery by avoiding redundant downloads):
  □ URLCache configured: memoryCapacity(4MB) + diskCapacity(20MB)
  □ ETag / Last-Modified headers respected for conditional GET requests
  □ URLSession.shared for standard requests (uses system cache)
  □ URLSession(configuration: .ephemeral) ONLY for privacy-critical requests
    (password reset, 2FA verification) — NOT for general API calls

Fix all issues found. Document thermal-heavy operations in BUILD_ERRORS.md.
CHECKPOINT + COMMIT.
```

---

### TASK_7.5: memory-audit (NEW)
**type:** prompt_execute
**action:**
```
MEMORY AUDIT CHECKLIST:

RETAIN CYCLES:
  □ All @escaping closures use [weak self]
  □ All Task blocks use [weak self] or explicit captures
  □ Timer invalidated in deinit
  □ Combine: AnyCancellable stored in Set<AnyCancellable>

IMAGE MEMORY:
  □ All images downsampled to display size before UIImage creation
  □ NSCache: countLimit = 100, totalCostLimit = 50MB
  □ AsyncImage: .transaction used for fade, phase handling correct

LARGE DATA:
  □ SwiftData: fetchLimit on all queries (no "load all")
  □ Filtering via #Predicate (not in-memory filter)
  □ Large media (video/audio) streamed, not fully loaded

MEMORY PRESSURE:
  □ NotificationCenter.didReceiveMemoryWarningNotification handled
  □ Handler clears: imageCache + non-essential in-memory state

Fix ALL. CHECKPOINT + COMMIT after each fix.
```

---

### TASK_7.6: binary-hardening-audit (NEW — MANDATORY for ALL apps)
**type:** prompt_execute
**skill:** `skills/advanced/swift-security-expert/SKILL.md`
**action:**
```
Read skills/advanced/swift-security-expert/references/common-anti-patterns.md
Read skills/advanced/swift-security-expert/references/credential-storage-patterns.md

BINARY HARDENING CHECKLIST:

BUILD SETTINGS (verify in Release configuration):
  □ STRIP_SWIFT_SYMBOLS = YES
  □ DEAD_CODE_STRIPPING = YES
  □ GCC_OPTIMIZATION_LEVEL = s (optimize for size — harder to reverse)
  □ ENABLE_TESTABILITY = NO (for Release)
  □ DEBUG_INFORMATION_FORMAT = dwarf-with-dsym (symbols in dSYM, NOT in binary)
  □ OTHER_SWIFT_FLAGS must NOT contain -Onone in Release
  □ GCC_SYMBOLS_PRIVATE_EXTERN = YES (marks symbols as private extern)

BINARY SCANNING (run on built product — catch what source review misses):
  □ String literals audit:
    strings $(BUILT_PRODUCTS_DIR)/$(PRODUCT_NAME).app/$(PRODUCT_NAME) \
      | grep -iE "api|key|secret|token|password|bearer|sk-|pk-|aws"
    → Any match = BLOCKER (fix by moving to .xcconfig + Keychain)

  □ Symbol audit (sensitive class names exposed):
    nm -arch arm64 $(BUILT_PRODUCTS_DIR)/$(PRODUCT_NAME).app/$(PRODUCT_NAME) \
      | grep -v " U " | grep -iE "password|credential|payment|auth"
    → Review all matches — internal symbols should not expose sensitive domain names

  □ PIE (Position Independent Executable) enabled:
    otool -hv $(BUILT_PRODUCTS_DIR)/$(PRODUCT_NAME).app/$(PRODUCT_NAME) | grep PIE
    → Must show "PIE" flag

  □ Stack protection:
    otool -Iv $(BUILT_PRODUCTS_DIR)/$(PRODUCT_NAME).app/$(PRODUCT_NAME) \
      | grep "stack_chk"
    → Must show ___stack_chk_guard

LINKED LIBRARIES:
  □ No debug/test frameworks linked in Release:
    otool -L $(BUILT_PRODUCTS_DIR)/$(PRODUCT_NAME).app/$(PRODUCT_NAME) \
      | grep -iE "XCTest|test|debug"
    → Must return empty

  □ Verify no unexpected dynamic libraries injected (supply chain):
    otool -L ... | grep -v "/usr/lib\|/System\|@rpath\|@executable_path"

SPM DEPENDENCY AUDIT:
  □ Package.resolved committed and pinned to exact versions (not ranges)
  □ Review all dependencies for known CVEs:
    swift package show-dependencies --format json | python3 -c "
    import json,sys; deps=json.load(sys.stdin)
    print('\n'.join(f'{d[\"identity\"]} {d[\"version\"]}' for d in deps.get('dependencies',[])))"
  □ Minimize dependency count — each SPM package is an attack surface

OBJECTIVE-C RUNTIME EXPOSURE:
  □ @objc and @objcMembers annotations: audit all usages
    grep -rn "@objc\|@objcMembers\|NSObject" --include="*.swift" | grep -v "//\|Test"
    → Minimize: every @objc symbol is class-dump visible
  □ Swift classes that DON'T need ObjC interop: use `final` to prevent subclassing
  □ Sensitive model types: prefer pure Swift (not NSObject subclasses)

Fix ALL critical findings. Document accepted risks in docs/SECURITY_NOTES.md.
CHECKPOINT + COMMIT.
```

---

### TASK_7.7: build-release-verify
**type:** build_check
```bash
xcodebuild build \
  -scheme [AppName] \
  -configuration Release \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  SWIFT_TREAT_WARNINGS_AS_ERRORS=YES \
  | xcpretty
```
**goal:** 0 warnings in Release build (warnings as errors)

---

## PHASE_8: Release Prep (UPGRADED v4.3)

### TASK_8.0: final-quality-gate (MANDATORY before app icon)
**type:** prompt_execute
**action:**
```
PRODUCTION READINESS GATE — ALL must pass before TASK_8.1:

CODE QUALITY:
  □ 0 compiler warnings: SWIFT_TREAT_WARNINGS_AS_ERRORS=YES
  □ 0 force-unwrap in non-test code:
    grep -rn '[^!=!]![^=]' --include="*.swift" | grep -v "//\|Test\|Spec\|Mock"
  □ 0 print() in production:
    grep -rn 'print(' --include="*.swift" | grep -v '#if DEBUG\|//'
  □ 0 DispatchQueue.main in production:
    grep -rn 'DispatchQueue.main' --include="*.swift" | grep -v '//'
  □ 0 hardcoded secrets:
    grep -rn 'sk-\|api_key\s*=\|"Bearer \|password\s*=\s*"' --include="*.swift"
  □ 0 NSLocalizedString() — must use String(localized:) with .xcstrings:
    grep -rn 'NSLocalizedString' --include="*.swift"
  □ 0 TODO/FIXME in feature code (allowed in comments only):
    grep -rn 'TODO\|FIXME\|HACK\|XXX' --include="*.swift" | grep -v '//'

UI / EMOTION QUALITY:
  □ Every list screen tested: shows SkeletonView (not ProgressView) during load
  □ Every list screen tested: shows EmptyStateView with SF symbol + CTA
  □ Every error state shows: message + retry button + .error haptic fires
  □ Every primary button: spring scale press animation verified
  □ App tested: iPhone SE (375pt) + iPhone 16 Pro Max (430pt)
  □ App tested: Dynamic Type Accessibility XXL — no truncation, no overlap
  □ App tested: Dark Mode — all colors adaptive
  □ Contrast ratio: ≥ 4.5:1 body text, ≥ 3:1 large text
  □ VoiceOver: logical navigation order on all screens

PERFORMANCE:
  □ App launch < 400ms to first meaningful content (measure with Instruments)
  □ 60fps scroll on iPhone 12 (no dropped frames in Core Animation)
  □ Memory < 150MB typical use (Allocations instrument)
  □ No Leaks instrument warnings

SECURITY & BINARY:
  □ All TASK_7.3 checklist ✅
  □ All TASK_7.6 binary hardening ✅
  □ PrivacyInfo.xcprivacy present and accurate
  □ strings binary scan clean (no secrets in binary)
  □ PIE enabled in Release binary

STRING CATALOG:
  □ All Localizable.xcstrings keys present (zero missing translations for primary locale)
    xcodebuild -scheme [AppName] -showBuildSettings | grep PRODUCT_BUNDLE
    → Xcode will show ⚠️ for missing keys — must be 0 warnings

Log all failures to docs/RELEASE_BLOCKERS.md
DO NOT proceed to TASK_8.1 if any P0 blocker exists.
```

### TASK_8.1: app-icon — MANUAL_GATE (same as v4.2)

### TASK_8.2: privacy-manifest (UPGRADED)
**action:**
```
Review PROJECT_CONTEXT.md for privacy-sensitive APIs used.
Create PrivacyInfo.xcprivacy with:
  NSPrivacyAccessedAPITypes: all required reasons
  NSPrivacyCollectedDataTypes: accurate data collection disclosure
  NSPrivacyTracking: false (unless using tracking — must justify)
Cross-reference with TASK_7.3 security audit findings.
```

### TASK_8.3: version-bump (same as v4.2)

---

## PHASE_9: App Store Submission (same as v4.2)
**Run:** /release command

---

## PHASE_10: Post-Launch (same as v4.2, on-demand)

---

## PHASE_11: Documentation & Portfolio Generation (NEW in v4.4-WITH-DOCS)
**Command:** `/docs`  
**Skill:** `skills/docs/generate-project-docs/SKILL.md`  
**Trigger:** After Phase 10 (or standalone on any completed project)  
**Output:** `ProjectDocs/` — 26 professional files

### Why Phase 11 Exists
A shipped app without documentation is a missed opportunity. Phase 11 converts
your working codebase into:
- Senior-level hiring portfolio material
- Client-ready consulting case studies  
- Internal team knowledge base
- Interview preparation kit (20 Q&A, storytelling scripts, diagrams)

### TASK_11.1: Initialize ProjectDocs
**type:** setup
```bash
mkdir -p ProjectDocs/docs ProjectDocs/diagrams ProjectDocs/portfolio
git add ProjectDocs/ && git commit -m "[Phase 11] docs: Initialize structure"
```

### TASK_11.2: Generate Core Documentation (Docs 01–13)
**type:** prompt_execute  
**skill:** `skills/docs/generate-project-docs/SKILL.md`  
Run prompts 01–13 from `skills/docs/generate-project-docs/references/prompts.md` Section B.  
Each prompt → 1 Markdown file → git commit.

### TASK_11.3: Generate Extended Documentation (Docs 14–16)
**type:** prompt_execute  
Run prompts 14 (Security), 15 (Deployment), 16 (Onboarding).  
**Quality gate:** Security analysis must explicitly address OWASP Mobile Top 10.

### TASK_11.4: Generate Architecture Diagrams (1–5)
**type:** prompt_execute  
Run diagram prompts from Section C.  
**Quality gate:** All diagrams must use ACTUAL class/type names from codebase.

### TASK_11.5: Generate Portfolio Assets (D1–D5)
**type:** prompt_execute  
Run portfolio prompts D1–D5.  
**Priority output:** `INTERVIEW_CONTROLLER_ARCHITECT.md` — 20 Q&A with actual code examples.

### TASK_11.6: Final Verification + Commit
**type:** verification
```bash
TOTAL=$(ls ProjectDocs/docs/*.md ProjectDocs/diagrams/*.md ProjectDocs/portfolio/*.md 2>/dev/null | wc -l)
echo "Generated: $TOTAL/26 files"
grep -r "\[placeholder\]" ProjectDocs/ && echo "WARN: Placeholders found" || echo "PASS: No placeholders"
git add ProjectDocs/ && git commit -m "[Phase 11] docs: COMPLETE — $TOTAL files"
```

---


## UPGRADE SUMMARY v4.2 → v4.3

| Phase | What changed |
|-------|-------------|
| Phase 3 | +TASK_3.4 creates AppAnimations + full component library |
| Phase 3 | +TASK_3.5 creates AppError, ViewState<T>, AppRoute |
| Phase 3 | +TASK_3.6 creates KeychainManager + AppLogger (NEW) |
| Phase 4 | Algorithm upgraded: Animation/Security contracts read per-feature |
| Phase 4 | Post-feature mini-check with 9 quality gates |
| Phase 6 | +TASK_6.0 Emotion Audit (10-question delight check) |
| Phase 6 | +TASK_6.4 Writing for Interfaces |
| Phase 6 | +TASK_6.5 Animation Polish pass |
| Phase 7 | +TASK_7.2 Runtime Instruments checklist |
| Phase 7 | +TASK_7.3 Security Audit (was never called in v4.2!) |
| Phase 7 | +TASK_7.4 Battery/Thermal Audit (NEW) |
| Phase 7 | +TASK_7.5 Memory Audit (NEW) |
| Phase 8 | +TASK_8.0 Final Production Readiness Gate (NEW) |

---
*BUILD_WORKFLOW · iOS Claude Code Framework v24.8-OPTIMAL*
*Emotion-Driven · Protocol-First · Memory-Safe · Battery-Efficient · Secure*
