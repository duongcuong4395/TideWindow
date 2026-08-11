# CHECKPOINT — Session State
> LAST_UPDATED: 2026-08-11 12:08:00

## CURRENT_POSITION
PHASE: 3.5 | TASK_ID: 3.5.1 | TASK_NAME: select-prototype-screens | STATUS: WAITING

## ACTIVE_CONTEXT_SLICES
.claude/context/design-direction.md — Phase 3.5 (FW-19) generates
`.claude/context/design-vocabulary.md` FROM RENDERED alternatives scored against this thesis.
It is the only GENERATIVE gate in the framework, and per PHASE_ORDER it runs BEFORE Phase 4.

## INTERRUPTED_FILE
none

## LOOP BOUNDS
MAX_TASK_ATTEMPTS 3 · MAX_GATE_RETRIES 2 · MAX_CONSECUTIVE_TASKS 8 · MAX_BUILD_FAILURES 3
Consecutive tasks this run: 6 (3.3 → 3.8). Build failures: 2, both fixed same-task, none consecutive.

## COMPLETED_THIS_SESSION
- e33d5e8 | TASK_3.3 app entry, AppRoute, DI, `-screen` gate — verified on simulator both paths
- 8f9b9be | TASK_3.4 design system — 11 colour sets, generated AppMotion, SurfaceTier
- 5f465c8 | TASK_3.5 domain layer — AppError (17 codes), ViewState, entities, 5 repo protocols
- 61b0c87 | TASK_3.6 security layer — actor KeychainManager, un-loggable coordinates
- f7ec6b3 | TASK_3.7 + 3.8 → **Phase 3 COMPLETE**, 24 Swift files, 16 tests, 6 gates green

## NEXT_ACTION
Phase 3.5 — Visual Language Prototype (FW-19). Renders alternatives for selected screens and
extracts `design-vocabulary.md`. Note the workflow's own thinking-budget rule: **Phase 3.5 is a
"think hard" phase** — composition choice is a judgment call, and the budget is inherited by
subagents and by compaction.

## CARRIED DECISIONS AND OPEN ITEMS
1. **Bundle ID** is `com.CuongDD.TideWindow`; PRD §4 still says `com.tidewindow.ios`. Update the
   PRD before Requirements Lock. Phase 6 App Group / widget / Live Activity ids derive from the
   real value.
2. **Signing disabled until Phase 9** — marked block in `project.yml`. Archiving fails until reversed.
3. **PRD §6.1 "no incumbent ships a Live Activity" is false** (Fish & Tides, TidesPro, Tide Guide).
4. **PRD-G-14 not signable on the design direction alone** — 2 of 4 HIG anchors are corroborated,
   not fetched; Apple's HIG renders client-side.
5. **PRD §9.4 placeholder copy**: several messages name "[station name]", which `AppError` cannot
   supply. Shipped the accurate arg-free form; Phase 4 adds name-carrying variants.
6. **Two framework gate defects logged** to `.claude/agent-memory/known-issues.md`:
   FW-4 force-unwrap regex (false positive on `!x.isEmpty`, false negative on `)!`), and
   `security-scan.sh` scanning an unrelated app's binary from DerivedData.
7. Simulator destinations **must include `OS=`** or they do not resolve on this machine.
