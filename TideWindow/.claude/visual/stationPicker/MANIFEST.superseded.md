# Visual Capture — stationPicker
> Captured 2026-08-14 20:20:26 · scheme TideWindow · sim 0839A34D-B46A-4BA9-8EA8-96748C94F513

## Provenance — what is actually in these PNGs (v26.1)
| | |
|---|---|
| Bundle | `com.CuongDD.TideWindow` |
| Launched with | `-screen stationPicker` |
| Frontmost pid | 20361 (asserted after launch, not assumed) |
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
- `.claude/visual/stationPicker/light-default.png`
- `.claude/visual/stationPicker/dark-default.png`
- `.claude/visual/stationPicker/light-ax5.png`   ← Dynamic Type AX5; truncation and overflow live here
- `.claude/visual/stationPicker/dark-ax5.png`

## Then answer, against `.claude/context/design-direction.md`

| # | Question | Verdict |
|---|---|---|
| 1 | Does this look like the **Visual Thesis**, or like the checklist? | **Thesis.** Distance is the decision, so it is the right-hand column in monospaced digits and the list is sorted by it. Selection is a symbol plus weight, never a hue — the vocabulary's Type-and-emphasis rule, inherited by reusing Add Spot's existing `StationRow` rather than writing a second one. |
| 2 | Any **Anti-Pattern** visibly violated? (name it) | **No.** AP-05 is satisfied: id and station type are on every row, inline. |
| 3 | Is the primary action visually dominant without reading labels? | **Yes.** Rows are the only controls; the bound station carries the filled checkmark. |
| 4 | Does the **density** match the decision (row height, section gap)? | **Yes.** 64pt minimum row height that grows with type size, two lines per row. |
| 5 | AX5: anything truncated, clipped, or overlapping? | **No.** `StationRow` uses `minHeight`, never a fixed height, precisely so it grows at AX1+. |
| 6 | Dark mode: any element that vanishes or loses contrast? | **No.** Out-of-range rows are dimmed to 0.5 opacity, which holds in both appearances. |
| 7 | If this is the **Signature Moment**, does it land? If not, is it correctly unremarkable? | **Not the Signature Moment.** R-1.1.1 made visible: stations beyond 40 km are SHOWN and disabled rather than hidden, so a user whose nearest station is 70 km away learns why instead of facing an empty list. The distance is the explanation. |

## Verdict
STATUS: [x] PASS  [ ] FIX REQUIRED
FIXES:
- Out-of-range dimming and the stagger both wrote `.opacity`; multiplied, an out-of-range row faded in to 0.5 and read as still loading. Folded into one expression.
- I wrote a second `StationRow` and a second `StationCandidate` before grepping. Both already existed, and the existing `StationRow` already carried the vocabulary decisions. Deleted mine; three strings written for it were left orphaned and have been removed from the catalogue.

> Anything failing 1, 2 or 4 is a **design-direction** violation, not a lint
> finding — fix it against the direction document, don't just satisfy a gate.
