---
paths:
  - "**/Features/**/*.swift"
  - "**/Sources/**/Features/**"
---
# Feature Implementation Algorithm v24.14-OPTIMAL
# Read this file COMPLETELY before writing any feature code.

## PRE-STEP-0 — Nested CLAUDE.md companion (v24.14, first task of a NEW feature only)
If `Features/[FeatureName]/CLAUDE.md` doesn't exist yet, create it with exactly
one line:
```
@.claude/context/features/[slug].md
```
Claude Code auto-loads a directory's `CLAUDE.md` the moment it reads/writes
any file inside it — so once this exists, every future task touching this
feature gets its Acceptance Criteria loaded automatically, even ones that
don't go through `/go` (a stray `/debug` session, a human opening the file
directly in Claude Code). This is a companion to the Context Slicing system
below, not a replacement for it — the slice file stays the single source of
truth; this is a 1-line pointer so the native directory-scoped loading
mechanism picks it up too. Skip if it already exists (don't overwrite on
every task — only the first one for a feature needs to create it).

## PRE-STEP — Read skills (MANDATORY before writing any code)
```
□ Read .claude/context/design-direction.md          (visual thesis + anti-patterns + signature moment — v25.0, READ FIRST)
   └ If this file does not exist, STOP. Run /design-direction. FW-GATE-15 is
     blocking for a reason: without it every choice the PRD doesn't answer
     defaults to the checklist, and the app converges on generic.
□ Read skills/core/protocol-first/SKILL.md          (repository/usecase pattern)
□ Read skills/core/viewstate-pattern/SKILL.md        (skeleton/empty/error layout)
□ Read skills/ui/emotion-design/SKILL.md             (animation + haptic spec) ← start here, not Phase 6
□ Read skills/ui/swiftui-design-principles/SKILL.md  (spacing/type/color system)
□ Read skills/ui/writing-for-interfaces/SKILL.md     (UX copy patterns — zero-ambiguity)
□ Read .claude/context/design-system.md              (Animation Contract for this feature's screens — PRD §13)
□ Read .claude/context/nfr-security.md                (Security Contract for this feature — PRD §14)
□ Read .claude/context/ux-behavior.md                 (UX Psychology — JTBD + cognitive load — PRD §15)
□ Read .claude/context/interaction.md                 (Interaction Choreography — gestures/transitions/haptics — PRD §16)
□ Read .claude/rules/ux-hig-enforcement.md           (Apple HIG gates + edge-case checklist)
□ CONDITIONAL (v25.0): if PROJECT_CONTEXT.md iOS Minimum >= 26 →
     Read skills/ui/swiftui-liquid-glass/SKILL.md and record a per-surface
     adopt/skip decision in design-direction.md's Decision Log. Before v25.0
     this skill existed but no phase, rule or gate could reach it — it was
     shipped, indexed as "premium UI", and unreachable.
□ CONDITIONAL (v26.1): if THIS feature owns the screen named in
     design-direction.md's §Signature Moment →
     Read skills/ui/signature-effects/SKILL.md. It is the only place the token
     ban bends: constants for that one moment are tagged
     `// DESIGN: signature — <reason>`, and FW-11 honours that tag ONLY while a
     Signature Moment is actually declared (v26.1 F-12). Every other feature
     builds from tokens. If two features both claim the moment, FW-15 was
     passed too loosely — go back to /design-direction rather than tagging both.
```

## PRE-STEP-B — Design decisions this feature needs (v25.0)
Before STEP 1, list every visual decision this feature requires that the PRD
does NOT specify (empty-state illustration size, row density on this screen,
whether the primary CTA is filled or tinted, whether this list gets a section
header...). For each: resolve it from `design-direction.md`, and if the
direction doesn't cover it, decide + append one line to that file's Decision
Log. Do not resolve it silently against the nearest checklist item — that is
the exact mechanism that produces uniform, characterless output.

## STEP 1 — Domain Layer (protocols only — no concrete types, no imports)
- [Name]Repository protocol + [Name]UseCase protocol if business logic needed
- AppError cases for all feature error scenarios
- GATE: Zero concrete types / SwiftUI / UIKit in Domain/
- CHECKPOINT + COMMIT

## STEP 2 — Data Layer (impl + mock ALWAYS together)
- [Name]RepositoryImpl.swift
- Mock[Name]Repository.swift  ← same folder, same PR
- GATE: protocol method count == impl count == mock count
- CHECKPOINT + COMMIT

## STEP 3 — ViewModel (@Observable @MainActor, ViewState<T>)
- state: ViewState<[DataType]> — MANDATORY
- load(forceRefresh:) with correct guard (idle || empty || error || forceRefresh)
- All async: Task { [weak self] in guard let self else { return } ... }
- All errors → state = .error(AppError(from: error))
- Injected via init(repository: any [Name]Repository)
- GATE: Zero SwiftUI/UIKit imports; ThreadSanitizer 0 warnings
- CHECKPOINT + COMMIT

## STEP 4 — View (body < 150 lines — extract named subviews aggressively)
- Switch on ViewState<T>: [Feature]SkeletonView / content / EmptyStateView / ErrorStateView
- ALL buttons: named ButtonStyle with spring + haptic
- ALL transitions: AppMotion presets only (no hardcoded durations)
- ALL lists: stagger animation + reduced motion fallback
- ALL strings: String(localized:) with .xcstrings keys (zero hardcoded text)
- Accessibility: label + hint + value on every interactive element
- @Environment(AppDependencies.self) for dependency access
- GATE: Compiles clean; no force-unwrap; no DispatchQueue.main
- CHECKPOINT + COMMIT

## STEP 5 — Tests
- @Test for every Given/When/Then row in this feature's `.claude/context/features/[slug].md` ACs
- Cover: happy path + empty + error(networkUnavailable) + forceRefresh + reduced motion
- Mock repositories — never real SwiftData, never real network
- GATE: Coverage ≥ target in `.claude/context/nfr-security.md`
- CHECKPOINT + COMMIT

## POST-FEATURE MINI-CHECK (run before marking ✅ DONE)
```
□ Skeleton layout matches real content shape?
□ Empty state: SF symbol + motivational headline + CTA action?
□ Error state: message + retry button + .error haptic?
□ All buttons: scaleEffect(0.97) + spring + HapticFeedback.impact(.light)?
□ List items stagger with 50ms delay per item?
□ Success action fires HapticFeedback.notification(.success)?
□ @Environment(\.accessibilityReduceMotion) respected? (H-04 — not the UIKit global)
□ No PII in AppLogger calls?
□ Sensitive data → Keychain, not UserDefaults?
□ SkeletonView has .onDisappear { isAnimating = false; phase = 0 }?
□ loadTask cancelled in .onDisappear?
```
