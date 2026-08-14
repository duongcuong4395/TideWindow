# Visual Capture — dataSources
> Captured 2026-08-14 20:08:55 · scheme TideWindow · sim 0839A34D-B46A-4BA9-8EA8-96748C94F513

## Provenance — what is actually in these PNGs (v26.1)
| | |
|---|---|
| Bundle | `com.CuongDD.TideWindow` |
| Launched with | `-screen dataSources` |
| Frontmost pid | 16205 (asserted after launch, not assumed) |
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
- `.claude/visual/dataSources/light-default.png`
- `.claude/visual/dataSources/dark-default.png`
- `.claude/visual/dataSources/light-ax5.png`   ← Dynamic Type AX5; truncation and overflow live here
- `.claude/visual/dataSources/dark-ax5.png`

## Then answer, against `.claude/context/design-direction.md`

| # | Question | Verdict |
|---|---|---|
| 1 | Does this look like the **Visual Thesis**, or like the checklist? | **Thesis.** §0.5.4's position that provenance is the product. The attribution strings are rendered VERBATIM and selectable, not paraphrased into friendlier prose. |
| 2 | Any **Anti-Pattern** visibly violated? (name it) | **No.** |
| 3 | Is the primary action visually dominant without reading labels? | **N/A.** Three licence sections and a privacy note; the only actions are outbound links to each source's own licence page. |
| 4 | Does the **density** match the decision (row height, section gap)? | **Yes.** One section per source, attribution then explanation then link. |
| 5 | AX5: anything truncated, clipped, or overlapping? | **No.** Every string is `fixedSize(horizontal: false, vertical: true)` and wraps. |
| 6 | Dark mode: any element that vanishes or loses contrast? | **No.** |
| 7 | If this is the **Signature Moment**, does it land? If not, is it correctly unremarkable? | **Not the Signature Moment.** It is a LICENCE OBLIGATION — MET Norway requires CC BY 4.0 credit and OSM requires ODbL credit — and it also answers §20.2 plainly: coordinates are truncated to 4 decimals and never sent with a spot name. |

## Verdict
STATUS: [x] PASS  [ ] FIX REQUIRED

FIXTURE ARTIFACT, not a defect: the back button reads "Windows". `-screen`
pushes onto whichever tab is selected, which defaults to Windows. In real use
this screen is pushed from Settings (§12.2) and the back label reads "Settings".

FIXES:
- None. R-4.2.1 is a licence requirement rather than a design decision, so the screen is built to state it exactly.

> Anything failing 1, 2 or 4 is a **design-direction** violation, not a lint
> finding — fix it against the direction document, don't just satisfy a gate.
