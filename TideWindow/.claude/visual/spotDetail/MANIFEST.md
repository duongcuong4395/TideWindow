# Visual Capture — spotDetail
> Captured 2026-08-15 08:55:45 · scheme TideWindow · sim 0839A34D-B46A-4BA9-8EA8-96748C94F513

## Provenance — what is actually in these PNGs (v26.1)
| | |
|---|---|
| Bundle | `com.CuongDD.TideWindow` |
| Launched with | `-screen spotDetail` |
| Frontmost pid | 12676 (asserted after launch, not assumed) |
| Distinct renders | 4 of 4 |

RENDER-DISTINCTNESS: 4 of 4
DUPLICATE-PAIRS: none

<!-- v26.3 (F-23). Two byte-identical PNGs mean the four-render matrix
collapsed: either the appearance / Dynamic Type override did not apply, or the
screen ignores that axis. `--verify` FAILS while DUPLICATE-PAIRS is anything
other than `none`. If the duplication is genuinely correct for this screen —
a full-bleed image with no adaptive colour and no text, say — record why, with
a real reason of at least 12 characters, on its own line, **unindented**:

    DISTINCTNESS-ACCEPTED: <your reason here>

The example above is indented on purpose: `--verify` anchors its search at the
start of a line (`^DISTINCTNESS-ACCEPTED:`), so this template cannot satisfy
its own check. A worked example that counts as the answer is how a gate ends up
passing on the strength of its own instructions.

An exception keyed to nothing is the check with extra steps. -->


Before v26.1 this block did not exist because there was nothing true to put in
it: the script never installed or launched anything, so the four PNGs were of
whatever the simulator was already showing. If you are reading a MANIFEST with
no Provenance table, the captures beneath it are not evidence of anything.

## ⛔ FW-GATE-16 IS NOT SATISFIED BY THIS FILE EXISTING

The gate is satisfied when you have **opened all four PNGs with the Read
tool** and written the verdict below. A capture nobody looks at is exactly
the state the framework was in before v25.0 — the capability existed and was
never used.

## Read these four, in order
- `.claude/visual/spotDetail/light-default.png`
- `.claude/visual/spotDetail/dark-default.png`
- `.claude/visual/spotDetail/light-ax5.png`   ← Dynamic Type AX5; truncation and overflow live here
- `.claude/visual/spotDetail/dark-ax5.png`

## Then answer, against `.claude/context/design-direction.md`

| # | Question | Verdict |
|---|---|---|
| 1 | Does this look like the **Visual Thesis**, or like the checklist? | **Thesis.** Header carries station, id, datum and distance inline; the readout reads "0.2 m MLLW" with its observation time; the curve labels the two published extremes it was derived from. |
| 2 | Any **Anti-Pattern** visibly violated? (name it) | **No.** AP-03: the only filled region is the accent band. AP-05 goes through `MeasurementText`. AP-01: the verdict is the word 'Go'. |
| 3 | Is the primary action visually dominant without reading labels? | **Yes.** The Arm CTA is the only filled control, in `colorPrimary` per DV-04 so the accent stays with the Window Band. |
| 4 | Does the **density** match the decision (row height, section gap)? | **Yes.** Chart dominant, three readouts on one row, CTA, Tier 2 on scroll. |
| 5 | AX5: anything truncated, clipped, or overlapping? | **No.** The readout row stacks at accessibility sizes; the screen scrolls. |
| 6 | Dark mode: any element that vanishes or loses contrast? | **No.** Curve, band, extreme labels and readouts all hold in dark. |
| 7 | If this is the **Signature Moment**, does it land? If not, is it correctly unremarkable? | **Yes — the Signature Moment, now complete.** §5.4's bracketing extremes are labelled with their published times and heights rather than left as bare dots. |

## Verdict
STATUS: [x] PASS  [ ] FIX REQUIRED

Written AFTER the final capture.

FIXES (TASK_6.4):
- The Arm button said "Arm Window" even when the window WAS armed, and
  `ArmWindowViewModel.disarm()` — implemented and tested since F-004 — had no
  caller anywhere in the app. A user could commit to a window and had no way to
  take it back short of letting it expire. The button now toggles, and the
  first-time explanation gives way to "Armed. The countdown is on your Lock
  Screen" once the countdown itself is the model.
- Found by the STRING audit: `spot_detail.disarm` was an orphaned key, which is
  what an unbuilt affordance looks like from the catalogue's side.

> Anything failing 1, 2 or 4 is a **design-direction** violation, not a lint
> finding — fix it against the direction document, don't just satisfy a gate.
