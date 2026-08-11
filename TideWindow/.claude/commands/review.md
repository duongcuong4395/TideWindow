# /review — 5-Layer iOS Code Review

## Purpose
Deep code review against PRD, domain rules, and all 17 Swift patterns.
Produces `file:line → exact fix` output grouped by P0/P1/P2 severity.

## ⛔ Scope
This command is **read-only / report-only** — it produces fix suggestions, it does not edit files. If the user wants the P0 fixes applied, that is a separate explicit follow-up request.

## Step 1: Load context
0. (v24.12, if `.claude/context/` exists) `bash scripts/context-slice-audit.sh` — if it reports unresolved PRD changes, say so in the review output before anything else; a review against a stale slice is reviewing against outdated requirements.
1. (context-slice reuse — v24.11/v24.13) If the slice(s) below are already
   loaded in this session's context (not lost to a compaction since last
   read) → REUSE, don't re-read from disk. Otherwise:
   - Read `.claude/context/domain-model.md` → domain rules (moved out of
     `PROJECT_CONTEXT.md` in v24.10; that file is index-only now)
   - Read `.claude/context/features/[feature-slug].md` for the feature(s) in
     scope → acceptance criteria. If the diff spans a quality-gate concern
     (security/perf/accessibility) rather than one feature, read
     `.claude/context/nfr-security.md` instead; if it spans UX/interaction
     concerns (GATE 13/14), read `.claude/context/ux-behavior.md` and/or
     `.claude/context/interaction.md`
2. Read `.claude/rules/swift-forbidden.md` → forbidden list
3. Read `.claude/rules/swift-patterns.md` → all 17 required patterns
4. Read `.claude/skills/quality/perf-security-audit/SKILL.md`
5. Scope: user-specified file/folder, or latest git diff if unspecified

## Step 2: Layer 1 — Swift API & Forbidden Patterns
Grep each file against forbidden list. Flag exact line + migration:

| Forbidden | Required replacement |
|-----------|---------------------|
| `foregroundColor()` | `foregroundStyle()` |
| `cornerRadius()` | `.clipShape(.rect(cornerRadius:))` |
| `@ObservableObject` | `@Observable` |
| `@StateObject` / `@ObservedObject` | `@State` (for @Observable) |
| `DispatchQueue.main.*` | `await MainActor.run {}` |
| `NavigationView` | `NavigationStack(path:)` |
| `AnyView` | `@ViewBuilder func` or `Group` |
| `NSLocalizedString(...)` | `String(localized:)` |
| `Text("English string")` | `Text(String(localized: "key"))` |
| `!force_unwrap` | `guard let` / `??` / `if let` |

## Step 3: Layer 2 — Architecture & Protocol Rules
```
□ Every service/repo: protocol defined? (concrete type in Domain = FORBIDDEN)
□ ViewModel uses ViewState<T>? (direct @Published array = P0)
□ ViewModel guard: idle || empty || error || forceRefresh? (missing error = P0)
□ Dependencies injected via init(repository: any Proto)? (singleton in View = P0)
□ @Environment(AppDependencies.self) used? (AppDependencies.shared in View = P1)
□ View body < 150 lines? (> 150 lines = extract named subviews — P1)
□ UseCase layer for business logic? (logic in ViewModel = P1)
```

## Step 4: Layer 3 — ViewState & UX Completeness
```
□ .loading → SkeletonView (NOT ProgressView) — P0 if missing
□ .empty → EmptyStateView with CTA action — P1 if missing
□ .error → ErrorStateView with retry button — P0 if missing
□ SkeletonView.onDisappear cancels animation — P0 if missing (battery drain)
□ loadTask assigned + cancelled in .onDisappear — P0 if missing
□ Task { [weak self] in guard let self } — P1 if retain cycle possible
```

## Step 5: Layer 4 — Emotion & Animation
```
□ All interactive elements: scaleEffect on press? (missing = P1)
□ All presses: spring animation + HapticFeedback.impact(.light)? (missing = P2)
□ List items: stagger 50ms delay per item? (missing = P2)
□ Appear transitions: opacity + offset + spring? (missing = P2)
□ Success action: HapticFeedback.notification(.success)? (missing = P2)
□ Error action: HapticFeedback.notification(.error)? (missing = P2)
□ ALL animations guarded by @Environment(\.accessibilityReduceMotion) via
  AppMotion.respecting(_:reduceMotion:)? (missing = P1; the UIKit global
  UIAccessibility.isReduceMotionEnabled is itself a P1 — SwiftUI does not observe it)
□ AppMotion presets used? (hardcoded .linear(duration: 0.3) = P2)
```

## Step 6: Layer 5 — Security & Privacy
```
□ Sensitive data (tokens, passwords) → Keychain? (UserDefaults = P0)
□ PII in AppLogger has privacy label (.private)? (missing = P0)
□ No hardcoded secrets/API keys? (present = P0 — commit blocker)
□ Auth network calls use URLSession(configuration: .ephemeral)? (missing = P1)
□ Input validated before use? (unvalidated user input = P1)
```

## Output Format
```
## 🔴 P0 — Must fix before merge (N issues)
- [FileName.swift:42] SkeletonView missing .onDisappear cancel → add: `.onDisappear { isAnimating = false; phase = 0 }`
- [UserViewModel.swift:28] ViewState guard missing .error case → add: `|| state == .error(.networkUnavailable)`

## 🟡 P1 — Fix before release (N issues)
- [HomeView.swift:103] View body is 187 lines → extract `HomeHeaderSection` and `HomeListSection` as named subviews

## 🟢 P2 — Enhancement (N issues)
- [ItemRow.swift:15] Missing stagger animation on list → wrap in ForEach enumerated + delay(Double(index) * 0.05)

## ✅ What's done well
- Protocol-first architecture: all 3 repositories have matching protocol + impl + mock ✅
- ViewState<T> correctly covers all 5 states ✅
- All animations respect @Environment(\.accessibilityReduceMotion) ✅

## Summary: [N] P0 · [M] P1 · [K] P2
```
