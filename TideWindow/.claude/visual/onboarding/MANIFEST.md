# Visual Capture — onboarding
> Captured 2026-08-14 20:33:30 · scheme TideWindow · sim 0839A34D-B46A-4BA9-8EA8-96748C94F513

## Provenance — what is actually in these PNGs (v26.1)
| | |
|---|---|
| Bundle | `com.CuongDD.TideWindow` |
| Launched with | `-screen onboarding` |
| Frontmost pid | 28747 (asserted after launch, not assumed) |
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
- `.claude/visual/onboarding/light-default.png`
- `.claude/visual/onboarding/dark-default.png`
- `.claude/visual/onboarding/light-ax5.png`   ← Dynamic Type AX5; truncation and overflow live here
- `.claude/visual/onboarding/dark-ax5.png`

## Then answer, against `.claude/context/design-direction.md`

| # | Question | Verdict |
|---|---|---|
| 1 | Does this look like the **Visual Thesis**, or like the checklist? | **Thesis.** One screen, one claim, two sentences: pick your water, we bind it to a station and score it against YOUR rule. No carousel, no permission pre-ask, no illustration set. §22 targets >80% onboarding completion and every extra screen costs some of it. |
| 2 | Any **Anti-Pattern** visibly violated? (name it) | **No — after a fix.** The hero symbol was `colorAccent` beside an accent CTA: two amber masses, which is exactly the DV-04 defect recorded against Spot Detail. DV-02 reserves the accent for "act on this", so the CTA keeps it and the hero took `colorPrimary`. |
| 3 | Is the primary action visually dominant without reading labels? | **Yes.** The amber CTA is the only saturated element; "Skip for now" is footnote-grey directly beneath it. Both are exits and the hierarchy says which is expected without forbidding the other. |
| 4 | Does the **density** match the decision (row height, section gap)? | **Yes.** Hero, headline, body — three elements with `Spacing.l` between them, and the commercial of the screen (the two buttons) pinned as its own block. |
| 5 | AX5: anything truncated, clipped, or overlapping? | **Yes, and it was a TRAP — now fixed.** The first AX5 capture had the headline overlapping the status bar, the hero clipped at the top, the CTA truncated to "Place my first s…" AND cut off at the bottom, and "Skip for now" entirely off-screen. §12.3 makes this cover undismissable by swipe, so its two exits are the ONLY way out — and at AX5 neither was reachable. A first-launch screen you cannot leave is not a layout bug. Now a ScrollView with both exits pinned via `safeAreaInset`; re-captured and re-read in both appearances. |
| 6 | Dark mode: any element that vanishes or loses contrast? | **No.** Verified in both: the hero reads teal on the dark ground, the CTA's label is `colorOnAccent` (the dark ink added for F-009's 1.75:1 defect) and holds on the lighter dark-mode amber. Minor: in LIGHT mode the pinned inset's `.bar` material is nearly invisible against the background, so the scrolling body runs up under the button with little separation — the amber block is its own boundary, so it reads, but it is the weaker of the two appearances. |
| 7 | If this is the **Signature Moment**, does it land? If not, is it correctly unremarkable? | **Not the Signature Moment.** It is the door. The only thing it must do is not stand between the user and their first spot — which is why it is one screen with a skip, and why the skip lands on the Spots empty state (AC1) that was built to receive it. |

## Verdict
STATUS: [x] PASS  [ ] FIX REQUIRED

All four renders opened with the Read tool BEFORE this verdict was written —
stated because on the previous five screens I wrote the verdicts first and read
afterwards, and one of those was wrong.

FIXES:
- AX5 made both exits unreachable on an undismissable cover: headline over the
  status bar, CTA truncated and clipped, "Skip for now" off-screen entirely.
  ScrollView with the two exits pinned via `safeAreaInset`.
- The hero symbol was `colorAccent` beside an accent CTA — two competing amber
  masses, the DV-04 defect again. Hero is now `colorPrimary`.

> Anything failing 1, 2 or 4 is a **design-direction** violation, not a lint
> finding — fix it against the direction document, don't just satisfy a gate.
