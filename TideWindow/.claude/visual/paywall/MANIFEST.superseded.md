# Visual Capture — paywall
> Captured 2026-08-14 19:24:05 · scheme TideWindow · sim 0839A34D-B46A-4BA9-8EA8-96748C94F513

## Provenance — what is actually in these PNGs (v26.1)
| | |
|---|---|
| Bundle | `com.CuongDD.TideWindow` |
| Launched with | `-screen paywall` |
| Frontmost pid | 33315 (asserted after launch, not assumed) |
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
| 1 | Does this look like the **Visual Thesis**, or like the checklist? | **Thesis.** No badges, no strike-through "was $59.99", no countdown, no "MOST POPULAR" ribbon. The strongest line on the screen is "Everything you've saved stays yours. Stop paying and your spots are archived, never deleted" — R-4.1.3 said out loud at the moment of purchase, which is the opposite of what a checklist paywall does. |
| 2 | Any **Anti-Pattern** visibly violated? | **No.** AP-01: the CTA fill is the ONLY accent on screen, exactly as the UI Spec requires. The plan chips signal selection with border weight, not colour, so nothing competes with it. |
| 3 | Is the primary action visually dominant without reading labels? | **Yes.** The amber CTA is the only saturated mass; "Not now" is a plain toolbar button and Restore is footnote-grey. The hierarchy reads correctly at a glance in all four renders. |
| 4 | Does the **density** match the decision? | **Yes.** Four feature lines, two plan chips, one terms block. The commercial block is separated from the marketing by the pinned bar's own material edge. |
| 5 | AX5: anything truncated, clipped, or overlapping? | **No — after a structural fix.** The first version was a plain `VStack`: at AX5 the feature list overlapped the navigation bar and the CTA, terms and both legal links were entirely off-screen with no way to scroll to them. AC5 requires them visible WITHOUT scrolling, which is impossible for the whole screen at AX5 — so the commercial block is pinned via `safeAreaInset` and only the marketing scrolls. The two links also wrapped mid-phrase ("Terms" above "of Use") and now stack. |
| 6 | Dark mode: any element that vanishes or loses contrast? | **No — after a real accessibility fix.** `PrimaryButtonStyle` used `textPrimary` on the accent fill. `colorAccent` is a deep amber in light mode and a LIGHT amber in dark, so the label inverted to near-white on light amber: **1.75:1**, below WCAG AA's 3.0 for large text, on the app's purchase button. New `colorOnAccent` token, dark in both appearances — 4.25:1 light, 9.59:1 dark. |
| 7 | If this is the **Signature Moment**, does it land? | **Not the Signature Moment, and deliberately quiet.** A paywall is where the temptation to shout is strongest; this one states what you get, what it costs, and what happens if you stop. |

## Verdict
STATUS: [x] PASS  [ ] FIX REQUIRED

FIXES (all applied and re-captured before this verdict was written):
- AX5 was structurally broken: content overlapped the nav bar and the CTA,
  terms and legal links were off-screen and unreachable. Restructured so the
  block AC5 protects is pinned at every type size.
- The CTA label measured 1.75:1 against its own fill in dark mode. Found by
  computing the pair by hand — `contrast-check.sh` PASSED throughout, because
  every pair in its table was text-on-BACKGROUND and none described text on a
  filled control. The pair is now in the gate, and negative-controlled: with
  the old colour it reports `1.75:1 < 3.0:1 required` and FAILS.
- The two legal links wrapped mid-phrase at AX5, on the one block App Store
  review reads.

> Anything failing 1, 2 or 4 is a **design-direction** violation, not a lint
> finding — fix it against the direction document, don't just satisfy a gate.
