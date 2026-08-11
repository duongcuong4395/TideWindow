# PHASE_4: Feature Implementation (UPGRADED v4.3)
> Slice of `docs/BUILD_WORKFLOW.md` (v25.2 Workflow Slicing) — `/go` reads ONLY this file
> for the current phase. Index + the rule for which slice to load: `docs/BUILD_WORKFLOW.md`.

---

## PHASE_4: Feature Implementation (UPGRADED v4.3)
**auto:** true
**note:** Tasks populated from PRD milestones by /init-prd

### TASK TEMPLATE — FEATURE ALGORITHM v4.3:

```
0. Read `.claude/context/design-vocabulary.md` FIRST (v26 — Phase 3.5 output).
   This is the CONTRACT: concrete, measured, falsifiable rules proven against
   rendered alternatives. Its "Rejected — do NOT reintroduce" section is
   binding on every screen.
   If it does not exist: run Phase 3.5. FW-19 is blocking.

0b. Read `.claude/context/design-direction.md` — the THESIS: emotional register,
   anti-patterns, the single signature moment, FW-8 exception list.
   If it does not exist: STOP. Run /design-direction. FW-15 is blocking.

   ⚠️ v26 — TWO DOCUMENTS, DIFFERENT JOBS, DELIBERATE ORDER.
   The direction says what the app should FEEL like and needs interpretation.
   The vocabulary says what a View must DO and does not. Read the contract
   first, fall back to the thesis only where the contract is silent. In v25.2
   there was only the thesis, so every screen re-interpreted it independently —
   which is exactly why twenty individually-correct screens still read as one
   generic app.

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

5a. INLINE GATES for every View in this feature (see .claude/gates/registry.json):
    FW-13 psychology · FW-14 choreography · UX-3 HIG · UX-4 motion language
    UX-5 zero-ambiguity copy · UX-6 edge-case UX
    Enforced by the phase text plus .claude/rules/ux-hig-enforcement.md;
    FW-13/FW-14 now run them as real judgments via the PostToolUse prompt-hook.

5b. DESIGN DECISIONS THIS FEATURE NEEDS (v25.2 — ported from
    `.claude/rules/feature-algorithm.md` PRE-STEP-B so it lands on the path
    /go actually takes):
    List every visual decision this feature requires that the PRD does NOT
    specify — empty-state illustration size, row density on this screen,
    whether the primary CTA is filled or tinted, whether this list gets a
    section header, what recedes when the hero is present.
    For each: resolve it from `design-vocabulary.md` FIRST, then
    `design-direction.md` where the vocabulary is silent. If neither covers it,
    decide — and APPEND THE RULE TO design-vocabulary.md, not just to a log.

    ⚠️ v26 — decisions must COMPOUND FORWARD. In v25.2 each screen logged its
    decision and the next screen re-derived the same question from scratch.
    Writing the rule into the vocabulary means screen 12 inherits what screen 5
    worked out. That accumulation is the difference between twenty consistent
    screens and twenty independently-correct ones.
    Do NOT resolve it silently against the nearest checklist item — that is
    the exact mechanism that produces uniform, characterless output.

6. Implement BOTTOM-UP:

   STEP 1: Domain Layer
     - Add Repository Protocol methods if missing
     - Verify AppError covers ALL error scenarios
     GATE FW-8 (architecture): bash scripts/gate-run.sh FW-8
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
     - ALL transitions: AppMotion presets (no hardcoded .easeInOut)
     - ALL haptics: HapticFeedback utility (no inline UIImpactFeedbackGenerator)
     - ALL lists: stagger animation pattern
     - ALL strings: Localizable.strings (zero hardcoded English in View)
     - Accessibility: label + hint + value on every interactive element
     GATE FW-3 (coverage ≥80%): bash scripts/gate-run.sh FW-3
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
       WHY HERE: the registry gives FW-16 `"phases": ["4","6"]` — "Phase 4 per
       feature · Phase 6 all screens" — but until v25.2 no Phase 4 task invoked it, only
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
