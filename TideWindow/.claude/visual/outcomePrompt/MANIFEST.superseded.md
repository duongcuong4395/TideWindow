# Visual Capture — outcomePrompt
> Captured 2026-08-12 23:15:17 · scheme TideWindow · sim 0839A34D-B46A-4BA9-8EA8-96748C94F513

## Provenance — what is actually in these PNGs (v26.1)
| | |
|---|---|
| Bundle | `com.CuongDD.TideWindow` |
| Launched with | `-screen outcomePrompt` |
| Frontmost pid | 66662 (asserted after launch, not assumed) |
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
| 1 | Does this look like the **Visual Thesis**, or like the checklist? | **Thesis.** The copy is the tell: "Your answer tunes the rule, not a rating." §22 makes this the app's only churn intervention, and the framing says the app wants to be CORRECTED, not reviewed. The checklist answer here is a 5-star row; this deliberately is not one. |
| 2 | Any **Anti-Pattern** visibly violated? | **No.** AP-01 — selection is a checkmark glyph, not a colour, so it survives Increase Contrast and colour-blind vision. AP-04 (celebration) — no confetti, no success flourish; §22 forbids it. The sheet sizes to its content and stays top-aligned per the vocabulary. |
| 3 | Is the primary action visually dominant without reading labels? | **Yes, and correctly disabled.** Save is the single accent-filled control; Skip is an outline. With nothing selected, Save renders at 0.38 opacity — visibly, not just semantically, unavailable. That distinction was a defect fixed back in F-001 and it holds here. |
| 4 | Does the **density** match the decision? | **Yes.** Four options at ≥44pt each, 16pt margins, 12pt internal rhythm. The four choices, both actions and the question fit the medium detent at default type with room left — the empty lower half the vocabulary says is correct. |
| 5 | AX5: anything truncated, clipped, or overlapping? | **Not now — it was, badly, and this is the fix.** The first render pushed the title "How was it?" — the screen's entire question — off the top of the detent, truncated every option to "Better than sc…" / "About as scor…" / "Worse than s…", and clipped Skip off the bottom. The user could not read what they were choosing between. Now: a `ScrollView`, labels that wrap, and `.medium`/`.large` both offered. Title visible, labels complete, everything reachable. |
| 6 | Dark mode: any element that vanishes or loses contrast? | **One to watch, not a fail.** The unselected circles are `AppColors.border`, which is genuinely faint against the dark surface. The label carries the meaning and the row is a 44pt target, so nothing is unreachable — but this is the row to re-measure at FW-6 in Phase 6, where WCAG ratios are actually computed rather than eyeballed. Recorded rather than waved through. |
| 7 | If this is the **Signature Moment**, does it land? If not, is it correctly unremarkable? | **Not the Signature Moment** — that is Spot Detail's Window Band. Correctly unremarkable: one accent control, no motion beyond the selection spring, no celebration. §22 is explicit that a celebratory response to "how was it" would be exactly wrong. |

## What reading the pixels caught here

Three defects on one sheet, all at AX5, none visible to any grep:

1. The **title scrolled out of view**. A medium detent with a fixed `VStack`
   simply cut the top off. The screen's question was not on the screen.
2. **Every option label truncated.** On a four-option question, the user could
   not read the options. Same class as the Windows time-range truncation and
   worse in consequence.
3. **Skip was clipped** off the bottom, so the "no thanks" affordance on an
   optional prompt was unreachable — for the users most likely to want it.

Also recorded, honestly: a revision of this fix auto-selected the `.large`
detent at accessibility sizes from `.onAppear`. The AX5 render showed it plainly
still at medium. Rather than keep a comment describing behaviour the pixels
contradict, the auto-selection was removed — `.medium`/`.large` are both offered
so the sheet can be dragged up, and the `ScrollView` is what actually guarantees
reachability. That part IS visible in the render.

## Verdict
STATUS: [x] PASS  [ ] FIX REQUIRED
FIXES:
- All three AX5 defects fixed in this commit; this MANIFEST describes the
  post-fix renders.
- Carried to Phase 6 FW-6: measure the unselected-circle contrast (`colorBorder`
  on `colorBackground`) against WCAG 1.4.11 rather than by eye.

> Anything failing 1, 2 or 4 is a **design-direction** violation, not a lint
> finding — fix it against the direction document, don't just satisfy a gate.
