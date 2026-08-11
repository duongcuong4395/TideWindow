# PHASE_1: Discovery & Prerequisites
> Slice of `docs/BUILD_WORKFLOW.md` (v25.2 Workflow Slicing) — `/go` reads ONLY this file
> for the current phase. Index + the rule for which slice to load: `docs/BUILD_WORKFLOW.md`.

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
