# Visual Capture — outcomePrompt
> Captured 2026-08-15 09:46:09 · scheme TideWindow · sim 0839A34D-B46A-4BA9-8EA8-96748C94F513

## Provenance — what is actually in these PNGs (v26.1)
| | |
|---|---|
| Bundle | `com.CuongDD.TideWindow` |
| Launched with | `-screen outcomePrompt` |
| Frontmost pid | 38383 (asserted after launch, not assumed) |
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
- `.claude/visual/outcomePrompt/light-default.png`
- `.claude/visual/outcomePrompt/dark-default.png`
- `.claude/visual/outcomePrompt/light-ax5.png`   ← Dynamic Type AX5; truncation and overflow live here
- `.claude/visual/outcomePrompt/dark-ax5.png`

## Then answer, against `.claude/context/design-direction.md`

| # | Question | Verdict |
|---|---|---|
| 1 | Does this look like the **Visual Thesis**, or like the checklist? | **Thesis.** "Your answer tunes the rule, not a rating." That single line is the whole positioning: this is private calibration, not a review, and §0.5 rejects the social layer outright. |
| 2 | Any **Anti-Pattern** visibly violated? (name it) | **No.** AP-04: no celebration on submit. Four plain options, one of which is "I didn't go" — the honest answer the app needs and most apps omit. |
| 3 | Is the primary action visually dominant without reading labels? | **Yes.** Save is the filled action; Skip is a bordered secondary. With Save disabled until a choice, Skip is correctly the only live control — the hierarchy tells the truth about what is possible. |
| 4 | Does the **density** match the decision (row height, section gap)? | **Yes.** Four options, one line each at default size, radio affordance right-aligned. |
| 5 | AX5: anything truncated, clipped, or overlapping? | **No.** Options wrap to two lines and the sheet scrolls — it is a `ScrollView`, added earlier for exactly this, so Skip stays reachable below Save. |
| 6 | Dark mode: any element that vanishes or loses contrast? | **No.** Verified in dark-AX5: options, radios and the filled Save all hold. |
| 7 | If this is the **Signature Moment**, does it land? If not, is it correctly unremarkable? | **Not the Signature Moment.** It is the loop that makes the rules improve. Its restraint is the point: a one-tap answer, never shown to another user (§22). |

## Verdict
STATUS: [x] PASS  [ ] FIX REQUIRED

FIXES:
- None this sweep. The AX5 scrolling fix predates it.

> Anything failing 1, 2 or 4 is a **design-direction** violation, not a lint
> finding — fix it against the direction document, don't just satisfy a gate.
