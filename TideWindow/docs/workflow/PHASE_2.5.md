# PHASE_2.5: Design Direction (NEW v25.0 — BLOCKING, runs before Phase 3)
> Slice of `docs/BUILD_WORKFLOW.md` (v25.2 Workflow Slicing) — `/go` reads ONLY this file
> for the current phase. Index + the rule for which slice to load: `docs/BUILD_WORKFLOW.md`.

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
