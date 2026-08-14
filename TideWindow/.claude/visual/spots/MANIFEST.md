# Visual Capture — spots
> Captured 2026-08-14 22:10:00 · scheme TideWindow · sim 0839A34D-B46A-4BA9-8EA8-96748C94F513

## Provenance — what is actually in these PNGs (v26.1)
| | |
|---|---|
| Bundle | `com.CuongDD.TideWindow` |
| Launched with | `-screen spots` |
| Frontmost pid | 70100 (asserted after launch, not assumed) |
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
- `.claude/visual/spots/light-default.png`
- `.claude/visual/spots/dark-default.png`
- `.claude/visual/spots/light-ax5.png`   ← Dynamic Type AX5; truncation and overflow live here
- `.claude/visual/spots/dark-ax5.png`

## Then answer, against `.claude/context/design-direction.md`

| # | Question | Verdict |
|---|---|---|
| 1 | Does this look like the **Visual Thesis**, or like the checklist? | **Thesis.** A directory that leads with the spot's NAME and its bound STATION ID in monospaced digits — provenance inline, never behind a tap (AP-05). No map thumbnails, no distance badges, no status pills. |
| 2 | Any **Anti-Pattern** visibly violated? (name it) | **No.** AP-05 is the one this screen could easily break by hiding the station binding behind a chevron; it is on every row. |
| 3 | Is the primary action visually dominant without reading labels? | **Yes.** The `+` is the only control in the bar and the only action on a populated list. On the empty state the single `PrimaryButtonStyle` CTA is the only thing on screen, per E01-F01 AC1's verbatim spec. |
| 4 | Does the **density** match the decision (row height, section gap)? | **Yes.** Two lines per row, hairline separators. Denser than Windows because a spot row carries no time range. |
| 5 | AX5: anything truncated, clipped, or overlapping? | **No.** Rows are two stacked `Text`s that wrap — verified in the AX5 render: 'Bodega Head North Jetty' and 'Tomales Bay Flats' both wrap to two lines with the station id intact beneath, nothing truncated or clipped. |
| 6 | Dark mode: any element that vanishes or loses contrast? | **No.** Row text uses `textPrimary`/`textSecondary`; both invert correctly, and the archived section stays `textSecondary` in each. |
| 7 | If this is the **Signature Moment**, does it land? If not, is it correctly unremarkable? | **Not the Signature Moment — correctly plain.** It is a directory. R-4.1.3's archived section is the one thing here with an argument to make: a downgraded user can SEE their spots still exist, which is what makes 'archived, never deleted' checkable rather than a claim. |

## Verdict
STATUS: [x] PASS  [ ] FIX REQUIRED

All four renders opened before this verdict was written.

NOTE ON PROCESS, third occurrence: a re-capture REGENERATES this file and wipes
the verdict. Twice before, an edit written before the final capture silently
vanished and the gate caught it. The rule that follows: write the verdict only
after the capture that will be the last one.

FIXES:
- TASK_6.0 Q5: this list had no stagger while Windows, Add Spot and Station
  Picker all did. Added, capped at `AppMotion.staggerCap` per H-05.

> Anything failing 1, 2 or 4 is a **design-direction** violation, not a lint
> finding — fix it against the direction document, don't just satisfy a gate.
