# Visual Capture — provenance
> Captured 2026-08-14 20:20:11 · scheme TideWindow · sim 0839A34D-B46A-4BA9-8EA8-96748C94F513

## Provenance — what is actually in these PNGs (v26.1)
| | |
|---|---|
| Bundle | `com.CuongDD.TideWindow` |
| Launched with | `-screen provenance` |
| Frontmost pid | 20141 (asserted after launch, not assumed) |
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
- `.claude/visual/provenance/light-default.png`
- `.claude/visual/provenance/dark-default.png`
- `.claude/visual/provenance/light-ax5.png`   ← Dynamic Type AX5; truncation and overflow live here
- `.claude/visual/provenance/dark-ax5.png`

## Then answer, against `.claude/context/design-direction.md`

| # | Question | Verdict |
|---|---|---|
| 1 | Does this look like the **Visual Thesis**, or like the checklist? | **Thesis.** §0.5.4 says provenance is the product. Every row here answers a question a user would otherwise have to trust: which station, what kind, which datum, how fresh — and each footer says why it matters rather than only what it is. |
| 2 | Any **Anti-Pattern** visibly violated? (name it) | **No.** AP-05 concerns provenance hidden behind a tap; the vocabulary requires station, id and datum INLINE on any screen showing a height, and Spot Detail's header still does that. This screen is the rest of the answer, not a substitute. |
| 3 | Is the primary action visually dominant without reading labels? | **N/A — no actions.** It is a reference screen. |
| 4 | Does the **density** match the decision (row height, section gap)? | **Yes.** Grouped list, three sections, one fact per row with an explanatory footer. |
| 5 | AX5: anything truncated, clipped, or overlapping? | **No.** `LabelledValue` stacks label above value at accessibility sizes. |
| 6 | Dark mode: any element that vanishes or loses contrast? | **No.** System grouped chrome inverts. |
| 7 | If this is the **Signature Moment**, does it land? If not, is it correctly unremarkable? | **Not the Signature Moment.** The datum footer is the one line that earns its place: 'A height means nothing without knowing which zero it is above' is R-1.2.2 stated as a reason rather than a rule. |

## Verdict
STATUS: [x] PASS  [ ] FIX REQUIRED
FIXES:
- "Last checked: 1 Jan 1 at 07:06". `BundledStationIndex` sets `.distantPast` deliberately — a bundled record was never fetched — and formatting it produced a year-1 date on the one screen whose entire job is making the data trustworthy. `Station.isFromBundledSnapshot` now says "Bundled with this version" instead, and the same fix applies to the Station Picker's index footer. Two tests pin it.

> Anything failing 1, 2 or 4 is a **design-direction** violation, not a lint
> finding — fix it against the direction document, don't just satisfy a gate.
