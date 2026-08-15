# Visual Capture — windows
> Captured 2026-08-15 09:44:55 · scheme TideWindow · sim 0839A34D-B46A-4BA9-8EA8-96748C94F513

## Provenance — what is actually in these PNGs (v26.1)
| | |
|---|---|
| Bundle | `com.CuongDD.TideWindow` |
| Launched with | `-screen windows` |
| Frontmost pid | 37279 (asserted after launch, not assumed) |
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
- `.claude/visual/windows/light-default.png`
- `.claude/visual/windows/dark-default.png`
- `.claude/visual/windows/light-ax5.png`   ← Dynamic Type AX5; truncation and overflow live here
- `.claude/visual/windows/dark-ax5.png`

## Then answer, against `.claude/context/design-direction.md`

| # | Question | Verdict |
|---|---|---|
| 1 | Does this look like the **Visual Thesis**, or like the checklist? | **Thesis.** The North Star surface: ranked rows where the answer is identifiable by bar length, weight and position alone. Day header, spot, time range, score track, one-line rationale — and the attribution footer R-4.2.1 requires. |
| 2 | Any **Anti-Pattern** visibly violated? (name it) | **No.** AP-01: the verdict is carried by track length and typographic weight, never a red/amber/green chip. Only the top-ranked `.go` row takes the accent (DV-02). |
| 3 | Is the primary action visually dominant without reading labels? | **Yes.** The top row is the answer — accent track, heaviest weight, position 1. |
| 4 | Does the **density** match the decision (row height, section gap)? | **Yes.** 64pt minimum rows that grow with type size; four facts per row, no section header bars. |
| 5 | AX5: anything truncated, clipped, or overlapping? | **No.** Verified in the RTL and AX5 passes: rows reflow, nothing truncates. |
| 6 | Dark mode: any element that vanishes or loses contrast? | **No.** Verified in both appearances. |
| 7 | If this is the **Signature Moment**, does it land? If not, is it correctly unremarkable? | **Not the Signature Moment** — that is Spot Detail's band — but it is the screen the app opens to, and it answers in one glance without chrome (the Tides Near Me borrow). |

## Verdict
STATUS: [x] PASS  [ ] FIX REQUIRED

FIXES:
- None this sweep. The only pixel delta since its last verified capture is the
  `AccentColor` tint from TASK_6.2, verified in both appearances on Settings,
  Paywall and Data Sources.

> Anything failing 1, 2 or 4 is a **design-direction** violation, not a lint
> finding — fix it against the direction document, don't just satisfy a gate.
