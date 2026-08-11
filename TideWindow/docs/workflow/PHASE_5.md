# PHASE_5: Integration & State Wiring
> Slice of `docs/BUILD_WORKFLOW.md` (v25.2 Workflow Slicing) — `/go` reads ONLY this file
> for the current phase. Index + the rule for which slice to load: `docs/BUILD_WORKFLOW.md`.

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
