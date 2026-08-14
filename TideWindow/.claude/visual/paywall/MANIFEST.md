# Visual Capture — paywall
> Captured 2026-08-15 00:18:14 · scheme TideWindow · sim 0839A34D-B46A-4BA9-8EA8-96748C94F513

## Provenance — what is actually in these PNGs (v26.1)
| | |
|---|---|
| Bundle | `com.CuongDD.TideWindow` |
| Launched with | `-screen paywall` |
| Frontmost pid | 26618 (asserted after launch, not assumed) |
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
- `.claude/visual/paywall/light-default.png`
- `.claude/visual/paywall/dark-default.png`
- `.claude/visual/paywall/light-ax5.png`   ← Dynamic Type AX5; truncation and overflow live here
- `.claude/visual/paywall/dark-ax5.png`

## Then answer, against `.claude/context/design-direction.md`

| # | Question | Verdict |
|---|---|---|
| 1 | Does this look like the **Visual Thesis**, or like the checklist? | **Thesis.** No badges, no strike-through pricing, no countdown, no 'MOST POPULAR' ribbon. The strongest line is 'Everything you've saved stays yours. Stop paying and your spots are archived, never deleted' — R-4.1.3 said out loud at the moment of purchase. |
| 2 | Any **Anti-Pattern** visibly violated? (name it) | **No.** AP-01: the CTA fill is the ONLY accent, exactly as the UI Spec requires. Plan chips signal selection by border weight, not hue. |
| 3 | Is the primary action visually dominant without reading labels? | **Yes, and improved by TASK_6.2.** The amber CTA is the only saturated mass; with the links now marine rather than iOS blue, nothing competes with it. 'Not now' is a plain toolbar button and Restore is footnote-grey. |
| 4 | Does the **density** match the decision (row height, section gap)? | **Yes.** Four feature lines, two plan chips, one terms block, with the commercial block separated by the pinned bar's own edge. |
| 5 | AX5: anything truncated, clipped, or overlapping? | **No.** The commercial block is pinned via `safeAreaInset` so terms, both legal links and the CTA stay on screen at every type size; the marketing scrolls above. |
| 6 | Dark mode: any element that vanishes or loses contrast? | **No.** The CTA label is `colorOnAccent`, dark in both appearances — added after it measured 1.75:1 against the dark-mode amber. Links and 'Not now' now use the palette's primary in both. |
| 7 | If this is the **Signature Moment**, does it land? If not, is it correctly unremarkable? | **Not the Signature Moment, and deliberately quiet.** A paywall is where the temptation to shout is strongest; this one states what you get, what it costs, and what happens if you stop. |

## Verdict
STATUS: [x] PASS  [ ] FIX REQUIRED

Written AFTER the final capture.

FIXES:
- TASK_6.2: the two legal links and 'Not now' rendered in iOS blue. They now
  carry `colorPrimary`, which also stops them competing with the amber CTA.

> Anything failing 1, 2 or 4 is a **design-direction** violation, not a lint
> finding — fix it against the direction document, don't just satisfy a gate.
