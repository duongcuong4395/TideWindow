# Visual Capture — factorBreakdown
> Captured 2026-08-14 09:12:56 · scheme TideWindow · sim 0839A34D-B46A-4BA9-8EA8-96748C94F513

## Provenance — what is actually in these PNGs (v26.1)
| | |
|---|---|
| Bundle | `com.CuongDD.TideWindow` |
| Launched with | `-screen factorBreakdown` |
| Frontmost pid | 18291 (asserted after launch, not assumed) |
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
| 1 | Does this look like the **Visual Thesis**, or like the checklist? | **Thesis.** The thesis is that the app shows its working. This sheet is that claim made checkable: 50 + 24 + 20 under a stated total of 94, each row naming the user's own threshold. No card chrome, no icons, no coloured verdict pills — rules on hairlines, which is the instrument register the vocabulary specifies. |
| 2 | Any **Anti-Pattern** visibly violated? | **No.** AP-03 (opaque score) is the one this screen exists to refute. AP-01 (decorative colour) — the only accent on screen is the Windows row behind the sheet; the sheet itself is monochrome plus the track fills. AP-05 (provenance behind a tap) does not apply: the thresholds ARE the provenance and they are inline. |
| 3 | Is the primary action visually dominant without reading labels? | **Yes, and correctly subordinate.** "Edit this rule" is the only control and reads as one, but it is outlined rather than filled — the dominant element is the "94 of 100" readout, which is right: this is a screen for reading, and editing is the exit. |
| 4 | Does the **density** match the decision? | **Yes.** Three rows, hairline-separated, one line of rule restatement each. Section gap between the total and the first row separates the answer from its decomposition. |
| 5 | AX5: anything truncated, clipped, or overlapping? | **No — after a fix.** The row switches to `AnyLayout` VStack so the label sits above its points. The medium detent DID cut the content off at AX5 with no indication the rest was a drag away; fixed via `adaptiveDetents`, which opens `.large` at accessibility sizes. Re-captured: title, subtitle, total and two full rows visible, third row's start showing. |
| 6 | Dark mode: any element that vanishes or loses contrast? | **No.** Row tracks stay visible against the elevated sheet background; the "Edit this rule" outline is legible in both. The filled-white appearance in light mode is the secondary style's surface, not an accent. |
| 7 | If this is the **Signature Moment**, does it land? | **This is the second half of it.** The Signature Moment is the Spot Detail curve; this sheet is what the score's tap opens (§5.6 "one tap away"). It lands on its own terms: the arithmetic reconstructs, and the thresholds are the user's words back to them. |

## Verdict
STATUS: [x] PASS  [ ] FIX REQUIRED
FIXES (all applied and re-captured before this verdict was written):
- The route `.factorBreakdown(windowId:)` resolved to the Phase 3 scaffold
  placeholder. The sheet was reachable only by tapping the score on Spot
  Detail. Added `FactorBreakdownLoader`; §12 lists this as a real route.
- The fixture's hand-written `score:` contradicted its own factors — the sheet
  rendered "50 + 24 + 20 pts" under a total of "82 of 100". On the one screen
  whose purpose is that the score can be taken apart and checked. `FixtureData`
  now derives the score from the factors using the scoring engine's weights.
- AX5 opened at the `.medium` detent, showing the title and one and a half
  rows. Three attempted fixes changed nothing because the PRESENTER
  (`RootView` + the `AppRoute` table) applies the detent from outside and wins;
  the byte-identical re-captures are what showed the fix wasn't landing.
- "cloud under 100%" presented a non-constraint as one of the user's own
  settings, three lines below a tide row correctly saying "any height".

> Anything failing 1, 2 or 4 is a **design-direction** violation, not a lint
> finding — fix it against the direction document, don't just satisfy a gate.
