# CHECKPOINT — Session State
> LAST_UPDATED: 2026-08-11 12:45:00

## CURRENT_POSITION
PHASE: 4 | TASK_ID: F-001 | TASK_NAME: Spot Capture & Station Binding | STATUS: IN_PROGRESS (STEP 1-3 done, STEP 4 View next)

## ACTIVE_CONTEXT_SLICES
.claude/context/design-vocabulary.md — **the operative contract for every View from here on**
(23 rules, 7 rejections, decided against rendered pixels) · .claude/context/design-direction.md
(the thesis, for anything the vocabulary is silent on) ·
.claude/context/features/e01-f01-spot-capture-station-binding.md (F-001's 12 P0 ACs)

## INTERRUPTED_FILE
none

## LOOP BOUNDS
MAX_TASK_ATTEMPTS 3 · MAX_GATE_RETRIES 2 · MAX_CONSECUTIVE_TASKS 8 · MAX_BUILD_FAILURES 3
Consecutive tasks this run: 1 (F-001 STEP 3). Build failures: 0. Test failures: 1, and the
TEST was wrong, not the code — see the commit and the note in AddSpotViewModelTests.

F-001 remaining:
  STEP 2 (partial) — SwiftDataSpotRepository + the @Model persistence layer. F-001 currently
    binds to MockSpotRepository. The Data-layer gate is satisfied for StationIndex, NOT for
    SpotRepository. This is outstanding, not implied-done.
  STEP 4 — the View: 3-step flow (map pin → station confirm → preset), StepDots, MapSpotPicker,
    StationRow. Must obey design-vocabulary.md, including R-1 (no card per list row) for the
    station list and the 64pt/24pt/16pt density.
  STEP 5 — the ACs that need the View: AC1 EMPTY_STATE, AC7 ANIMATION (reduceMotion),
    AC8 MEMORY_PRESSURE, AC10 INTERRUPTED_FLOW (@SceneStorage), AC11 DEEP_LINK, AC12 RTL.
  FW-GATE-16 — per-feature visual capture, once the View exists.

---

## Prototype Screens — TASK_3.5.1

Three screens, three different SHAPES. Chosen so the vocabulary they produce
governs the other seventeen.

| Role | Screen | Why this one |
|---|---|---|
| **Signature** | **Spot Detail** (tide curve + Window Band) | `design-direction.md` names The Window Band as the single signature moment, and this is the only screen it lives on in-app. If the band is not the brightest element here, the direction has failed at its own centre. |
| **Densest** | **Windows** (ranked verdict list) | Carries the most at once — spot name, score bar, verdict label, time range, rationale, day boundary — at up to 400 rows. It is also the screen Phase 4 replicates most: every list in the app inherits its row rhythm. Density is where a visual language either holds or collapses. |
| **Emptiest** | **Provenance** (station · datum · fetch times, medium sheet) | Sparsest content in the app: a station ID, a datum string, two timestamps. Picked over the zero-states deliberately — §14.6 already fixes every empty state's symbol, headline and CTA, so prototyping one would re-derive settled copy. Provenance has NO composition spec at all, it is the most concentrated expression of the thesis ("an instrument that shows its work"), and it sets sheet vocabulary for the 6 of 14 routes that present as sheets. |

**Shape check** — chart-with-pinned-CTA · scrolling list · small read-only sheet.
No two are the same shape, so none of the three teaches only what another already did.

**Deliberately NOT prototyped**: Rule Editor. It is the most complex screen (5+
decisions, progressive disclosure), but §5.4 already specifies its disclosure
order and §16.1 its gesture vocabulary. Prototyping a screen whose hard decisions
are already made spends the budget without buying information.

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
