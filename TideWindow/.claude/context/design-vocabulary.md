# Design Vocabulary — TideWindow
> Produced by Phase 3.5 (FW-19) on 2026-08-11 from SIX RENDERED compositions,
> three screens × two structural alternatives. Renders: `.claude/visual/phase-3.5/`.
>
> `design-direction.md` says what the app should FEEL like and needs interpretation.
> **This file says what a View must DO and does not.** Phase 4 reads both; this one
> is operative. Where they appear to disagree, this file was decided against pixels
> and wins — record the disagreement in the Decision Log rather than reinterpreting.

## Composition

- **One dominant element per screen, and on Spot Detail that element is the Window
  Band.** Not the score numeral, not the CTA. *(from SpotDetail/A. SpotDetail/B set
  the score at `.largeTitle` and the band immediately stopped being the brightest
  thing on screen — which the direction's own handoff calls a wrong screen.)*
- **A ranked list is an unbroken flow, not a stack of containers.** Rows are
  separated by rhythm; only a day boundary earns a rule. *(from Windows/A)*
- **Score is encoded as length on a shared horizontal track that begins at the same
  x on every row**, so two rows compare without an axis being drawn. *(from
  Windows/A. Windows/B's 4pt × 52pt vertical gauge rendered 82 and 74 as visually
  identical — the encoding failed at the one job it had.)*
- **Station, id and datum appear inline on any screen showing a height** — never
  only behind a tap. *(from SpotDetail/B, the one thing B did better than A.)*

## Depth & grouping

- **Ranked lists render entirely on Tier 0.** Tier 1 is for a surface that must be
  told apart from a peer, not for every row. *(from Windows/A vs /B: when every row
  is a card, "elevated" carries no information and the tier system spends itself.)*
- **Every styled surface goes through `SurfaceTierModifier`.** Border and shadow
  never co-occur — the modifier makes the combination unrepresentable.
- **A sheet sizes to its content and stays top-aligned.** *(from Provenance/A: the
  empty lower half is correct. Content does not stretch to fill a detent.)*

## Density

- **rowHeight 64pt minimum · sectionGap 24pt · screen margin 16pt.** Measured off
  the Windows/A render: five windows above the fold at 393pt width with the
  rationale intact.
- **A rationale gets 2 lines, never 1.** *(Windows/A truncated "— data from 05:12",
  deleting the exact staleness evidence that row's own confidence marker refers to.
  A one-line rationale silently destroys provenance, which is AP-05 territory.)*
- **Vertical score indicators are forbidden below 8pt wide**; horizontal tracks are
  2pt. Below 8pt a vertical bar cannot express a 8-point score difference.

## Type & emphasis

- **Emphasis is weight and position, never hue.** GO at `.headline` Semibold; every
  lesser verdict at `.subheadline` Regular in `colorTextSecondary`.
- **Accent marks the Window Band plus at most ONE control per screen.** The band is
  not an action and does not spend the budget; a second accent-filled control does.
  *(SpotDetail/A rendered the band and the Arm CTA as two competing amber masses —
  legal under the single-hue rule, wrong under the single-emphasis one.)*
- **Every timestamp is absolute.** No relative or interpreted time anywhere in the
  app. *(from the Provenance/B rejection.)*
- **Any value in a column or updating live uses `.monospacedDigit()`.**

## Motion

Decided once here so Phase 4 never re-picks per screen:

- Window Band fill → `AppMotion.windowBandFill` (linear, 1.0s tick). The only
  non-spring, non-interruptible motion in the app.
- Score-bar width change, rank re-sort → `AppMotion.verdictReveal`.
- Push / pop → `AppMotion.screenEnter` / `AppMotion.screenExit`.
- List appearance → `AppMotion.listItemAppear`, capped at `AppMotion.staggerCap`
  items, interval `AppMotion.staggerInterval`.
- Content loading → `TideSkeletonView` with `AppMotion.skeletonShimmer`. Never a
  `ProgressView` outside a submit button.
- Every spring passes through `AppMotion.respecting(_:reduceMotion:)`.

## Empty & sparse

- **A sparse screen keeps the same left margin and type scale as a dense one.**
  Sparseness is fewer rows, not larger type. *(from Provenance/A.)*
- **Sparse content stays top-aligned and does not float to vertical centre.**
- **A field row never restates the screen title.** *(Provenance/A rendered "Point
  Bonita" as both title and first value — visible redundancy in a screen whose whole
  job is to be scanned.)*

## Rejected — do NOT reintroduce

These were built, rendered, and beaten. Each is a specific thing a later refactor
could plausibly reintroduce, and the FW-13/FW-14 authoring hooks can fail a screen
against any of them.

| # | Rejected | Rejected by |
|---|---|---|
| R-1 | One card per list row — Tier 1 applied to every row of a ranked list | Windows/B |
| R-2 | Vertical score gauges narrower than 8pt; 4pt × 52pt made 82 and 74 indistinguishable | Windows/B |
| R-3 | Score numeral as the dominant element on Spot Detail — it demotes the Window Band | SpotDetail/B |
| R-4 | An accent band drawn as a full-height column instead of clipped under the curve; it swamps the 1.5pt stroke and stops reading as water level | SpotDetail/A **and** /B — a defect in the winner, fixed before Phase 4 |
| R-5 | Relative or interpreted time — "this morning", "good until 16:22" | Provenance/B |
| R-6 | Prose paraphrase as the primary provenance surface; it cannot be scanned for one field and reads as reassurance rather than as an instrument | Provenance/B |
| R-7 | Single-line rationale that truncates away a staleness timestamp | Windows/A — a defect in the winner, fixed above |

## Provenance

| Screen | Winner | Because | Date |
|---|---|---|---|
| Windows (densest) | **A — ledger** | Serves "decision in under 10 seconds": five windows above the fold with score lengths directly comparable on a shared track. B's cards cost roughly 40% more vertical space per row and its gauge geometry destroyed the comparison the direction relies on. | 2026-08-11 |
| Spot Detail (signature) | **A — chart dominant** | The direction's binding test is that the Window Band must be the brightest element present. Only A passes it. B is better at provenance and factor decomposition, and those are carried into A rather than lost. | 2026-08-11 |
| Provenance (sparsest) | **A — datasheet** | The thesis buys confidence from visible provenance, not reassurance. A is checkable against the NOAA page field by field, which is exactly what Persona 3 does before trusting the app. B interpreted the data and could not be scanned for a single field. | 2026-08-11 |

**Renders**: `.claude/visual/phase-3.5/` — six PNGs, one per composition.

**Process note, recorded rather than glossed:** TASK_3.5.3 specifies dispatching
`@ui-reviewer` as a subagent for the verdict. This session operates under a
standing instruction not to invoke subagents unless asked, so the verdicts above
were made by the main loop **reading the six rendered PNGs directly** — which is
the substance the task requires ("it must READ the rendered PNGs, not the source;
a source-only verdict is INCONCLUSIVE"). The reviewer's independence was not
obtained; the pixel-based basis was. If an independent verdict is wanted, dispatch
`@ui-reviewer` against `.claude/visual/phase-3.5/` with
`.claude/gates/prompts/vocabulary-lock.md`.

## Decision Log

Appended by Phase 4 when this file and another document disagree, per the
banner at the top: the disagreement is RECORDED, not reinterpreted.

| # | Disagreement | Resolution | Date |
|---|---|---|---|
| DV-01 | `ux-behavior.md` §15.4 says the Windows rationale is "one line truncated". This file's Density section and rejection **R-7** say two lines, never one — R-7 was raised BY the Windows/A render, where a single line truncated "— data from 05:12" and deleted the staleness evidence the same row's confidence badge points at. | **This file wins**, as its banner specifies: two lines. `ux-behavior.md` predates the render. AP-05 (a numeral without its provenance) is the anti-pattern a one-line rationale walks into. Flagged for the PO to correct §15.4. | 2026-08-11 |
| DV-02 | `ux-behavior.md` §15.4 says the top row is dominant "because it is the only row whose score bar is filled in `colorAccent`". The first Windows implementation filled accent for EVERY `.go` row. | **`ux-behavior.md` wins, and this file agrees with it** — the single-emphasis rule ("accent marks at most one control per screen") says the same thing from the other side. Three amber tracks were each legal alone and together spent the emphasis that makes the answer findable in ten seconds. Accent is now position-1 only; a second `.go` keeps its weight and its track length. Caught by FW-13 against the render, not by any grep. | 2026-08-11 |
| DV-03 | The Motion section says "every spring passes through `AppMotion.respecting(_:reduceMotion:)`". `WindowRow`'s score track does not. | **Deviation accepted, narrowly.** `respecting` substitutes an `easeInOut` at `AppDuration.fast` — a shorter fill animation. E02-F02 AC7 and PRD §14's named fallback for `verdictReveal` both require the bar to be SET to its final width with no fill animation at all. The token's own specified fallback beats the generic one. Applies to `verdictReveal` only. | 2026-08-11 |
| DV-04 | §15.4 and §13.1 specify the Arm CTA as `PrimaryButtonStyle` with a `colorAccent` fill. On Spot Detail that produces a SECOND solid accent mass beside the Window Band — the failure this file already recorded against the Phase 3.5 prototype ("the band and the Arm CTA as two competing amber masses"). | **This file wins**, per its banner. The Arm CTA on Spot Detail is filled in `colorPrimary`. It remains a FILLED primary action, so UX-3 ("primary actions use filled button style") still holds — only the hue moves, and the accent stays with the band, which the binding test requires to be the brightest element present. `PrimaryButtonStyle` gained a `fill` parameter defaulting to `colorAccent`, so every other screen is unchanged. Reached after three renders: raising the band's opacity from 0.30 → 0.55 → 0.85 made it WORSE at 0.85, because the band and the button then matched exactly. Opacity was the wrong lever. | 2026-08-12 |
| DV-05 | RTL: the app mirrors, but the TIDE CURVE does not. Verified 2026-08-15 by forcing `-AppleTextDirection YES -NSForceRightToLeftWritingDirection YES`: chrome, lists, readout order, score tracks and the tab bar all mirror correctly; the curve and its Window Band keep their left-to-right time axis. | **Deliberate, and recorded rather than left implicit.** The thesis is that the app is "checkable against the official NOAA page and wins". NOAA publishes every tide chart left-to-right; mirroring ours would make the one artifact the user is checking DISAGREE with the source they are checking against. The same reasoning E01-F01 AC12 applies to the map ("maps are geographic, not directional") and F-008 AC6 applies to the compass — both verified unmirrored in the same pass. The cost is that direction is no longer implied by layout, which is why §5.4's extreme labels were finally built in the same task: with published times ON the curve, an RTL reader reads direction from the data instead of inferring it. | 2026-08-15 |
