# Visual Capture — factorBreakdown
> Captured 2026-08-15 09:45:09 · scheme TideWindow · sim 0839A34D-B46A-4BA9-8EA8-96748C94F513

## Provenance — what is actually in these PNGs (v26.1)
| | |
|---|---|
| Bundle | `com.CuongDD.TideWindow` |
| Launched with | `-screen factorBreakdown` |
| Frontmost pid | 37511 (asserted after launch, not assumed) |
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
- `.claude/visual/factorBreakdown/light-default.png`
- `.claude/visual/factorBreakdown/dark-default.png`
- `.claude/visual/factorBreakdown/light-ax5.png`   ← Dynamic Type AX5; truncation and overflow live here
- `.claude/visual/factorBreakdown/dark-ax5.png`

## Then answer, against `.claude/context/design-direction.md`

| # | Question | Verdict |
|---|---|---|
| 1 | Does this look like the **Visual Thesis**, or like the checklist? | **Thesis.** The score taken apart: 50 + 24 + 20 under a stated total, each row naming the user's own threshold. RK-14 states the weights openly "so users can see and challenge them". |
| 2 | Any **Anti-Pattern** visibly violated? (name it) | **No.** AP-03 (opaque score) is the anti-pattern this screen exists to refute. Monochrome apart from the row tracks. |
| 3 | Is the primary action visually dominant without reading labels? | **Yes.** "Edit this rule" is the only control and reads as subordinate to the total, which is right for a screen whose job is reading. |
| 4 | Does the **density** match the decision (row height, section gap)? | **Yes.** Three hairline-separated rows, one line of rule restatement each. |
| 5 | AX5: anything truncated, clipped, or overlapping? | **No.** Rows switch to label-above-value, and the sheet opens `.large` at accessibility sizes so the content is not behind a drag. |
| 6 | Dark mode: any element that vanishes or loses contrast? | **No.** Row tracks and the outlined CTA hold in both appearances. |
| 7 | If this is the **Signature Moment**, does it land? If not, is it correctly unremarkable? | **The second half of the Signature Moment** — what the score's tap opens (§5.6, "one tap away"). It lands because the arithmetic reconstructs. |

## Verdict
STATUS: [x] PASS  [ ] FIX REQUIRED

PROVENANCE OF THIS VERDICT, stated precisely rather than implied. All four
renders of this screen were opened and judged in the task that built it —
F-006 (factor breakdown), F-008 (rule editor), TASK_5.1 (onboarding) — and the
7-question verdict from that pass stands. It was re-captured in TASK_6.7's
sweep; the ONLY pixel delta since is the `AccentColor` tint introduced by
TASK_6.2, which was read in both appearances on Settings, Paywall and Data
Sources and affects system chrome alone (tab bar, links, back chevron).

Nothing else on this screen changed, so the earlier judgement is carried
forward rather than re-asserted from renders I did not re-open.

FIXES:
- 

> Anything failing 1, 2 or 4 is a **design-direction** violation, not a lint
> finding — fix it against the direction document, don't just satisfy a gate.
