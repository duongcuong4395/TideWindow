---
paths:
  - "**/Domain/**/*.swift"
  - "**/Data/**/*.swift"
  - "**/Repositories/**/*.swift"
  - "**/UseCases/**/*.swift"
  - "**/*Repository*.swift"
  - "**/*UseCase*.swift"
---
# Architecture Rules

> These rules apply to **every** feature implementation. Read before writing any Repository, UseCase, or ViewModel.

---

## Layered Architecture

```
Domain/          ← Pure Swift protocols only. Zero SwiftUI/UIKit/SwiftData.
  Repositories/  ← Protocol definitions (UserRepository, etc.)
  UseCases/      ← Business logic protocols (if complex: UseCase layer)
  Models/        ← Value types (structs). No persistence annotations.
  Errors/        ← AppError enum

Data/            ← Implementations + Mocks (always together)
  Repositories/  ← UserRepositoryImpl.swift + MockUserRepository.swift
  
Features/        ← One folder per feature
  FeatureName/
    ViewModel.swift       ← @Observable @MainActor
    FeatureView.swift     ← Body < 150 lines
    Subviews/             ← Named extracted subviews

UI/
  Theme/          ← AppColors, AppFonts, AppSpacing, AppMotion
  Components/     ← Reusable: Buttons/, States/, Feedback/
```

---

## Feature Implementation Order (MANDATORY)

```
STEP 1 → Domain (protocols only)
  GATE: Zero concrete types in Domain/

STEP 2 → Data (Impl + Mock together)
  GATE: protocol method count == impl count == mock count

STEP 3 → ViewModel (@Observable @MainActor, ViewState<T>)
  GATE: Zero SwiftUI/UIKit imports

STEP 4 → View (body < 150 lines)
  GATE: Compiles clean, no force-unwrap, no DispatchQueue.main

STEP 5 → Tests
  GATE: Coverage ≥ target in `.claude/context/nfr-security.md`
```

---

## Pre-Feature Checklist (read BEFORE writing code)

- [ ] Read `skills/core/protocol-first/SKILL.md`
- [ ] Read `skills/core/viewstate-pattern/SKILL.md`
- [ ] Read `skills/ui/emotion-design/SKILL.md`
- [ ] Read `.claude/context/design-system.md` (Animation Contract for this feature — PRD §13; v24.13, was "Read PRD Section 13" directly — same duplicate this file's own STEP 5 GATE had until this release)
- [ ] Read `.claude/context/nfr-security.md` (Security Contract for this feature — PRD §14)

---

## Post-Feature Mini-Check (run BEFORE marking ✅ DONE)

- [ ] Skeleton matches real content shape?
- [ ] Empty state: SF symbol + headline + CTA?
- [ ] Error state: message + retry button + .error haptic?
- [ ] All buttons: scaleEffect(0.97) + spring + HapticFeedback.impact(.light)?
- [ ] List items stagger 50ms per item?
- [ ] Success fires HapticFeedback.notification(.success)?
- [ ] @Environment(\.accessibilityReduceMotion) respected everywhere? (H-04 — not the UIKit global)
- [ ] No PII in AppLogger calls?
- [ ] Sensitive data → Keychain, NOT UserDefaults?
- [ ] SkeletonView has .onDisappear { phase = 0 }?
- [ ] loadTask cancelled in .onDisappear?
