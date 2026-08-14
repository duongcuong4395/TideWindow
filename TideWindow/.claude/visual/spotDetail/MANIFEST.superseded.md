# Visual Capture — spotDetail
> Captured 2026-08-14 23:59:54 · scheme TideWindow · sim 0839A34D-B46A-4BA9-8EA8-96748C94F513

## Provenance — what is actually in these PNGs (v26.1)
| | |
|---|---|
| Bundle | `com.CuongDD.TideWindow` |
| Launched with | `-screen spotDetail` |
| Frontmost pid | 88079 (asserted after launch, not assumed) |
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
- `.claude/visual/spotDetail/light-default.png`
- `.claude/visual/spotDetail/dark-default.png`
- `.claude/visual/spotDetail/light-ax5.png`   ← Dynamic Type AX5; truncation and overflow live here
- `.claude/visual/spotDetail/dark-ax5.png`

## Then answer, against `.claude/context/design-direction.md`

| # | Question | Verdict |
|---|---|---|
| 1 | Does this look like the **Visual Thesis**, or like the checklist? | **Thesis.** "An instrument that shows its work." The header carries station name, id, datum and distance INLINE; the readout row reads "0.2 m MLLW" with its observation time beneath. Every number on screen says where it came from. |
| 2 | Any **Anti-Pattern** visibly violated? (name it) | **No.** AP-03: the only filled region on the chart is the accent band — no gradient under the curve. AP-05 is now enforced by the component the direction named, not by hand. AP-01: the verdict is 'Go' as a word beside the score, never a coloured chip. |
| 3 | Is the primary action visually dominant without reading labels? | **Yes.** The Arm CTA is the only filled control. Per DV-04 it is `colorPrimary`, not accent — the accent belongs to the Window Band, which the vocabulary's binding test requires to be the brightest element present. |
| 4 | Does the **density** match the decision (row height, section gap)? | **Yes.** Chart dominant (composition SpotDetail/A), three readouts on one row, CTA, then Tier 2 access points revealed on scroll. |
| 5 | AX5: anything truncated, clipped, or overlapping? | **No.** The readout row switches to a vertical stack at accessibility sizes; the screen scrolls. |
| 6 | Dark mode: any element that vanishes or loses contrast? | **No.** Curve stroke, band and readouts all hold in dark. |
| 7 | If this is the **Signature Moment**, does it land? If not, is it correctly unremarkable? | **Yes — this IS the Signature Moment.** The amber Window Band under the curve is the user's own rule made visible: its edges are the thresholds they set. It is the only lit element, and it is clipped UNDER the curve rather than drawn as a full-height column (the R-4 fix the vocabulary recorded). |

## Verdict
STATUS: [x] PASS  [ ] FIX REQUIRED

Written AFTER the final capture, per the rule the `spots` manifest recorded.

FIXES:
- TASK_6.1 migrated the height and gust readouts from a local `readoutColumn`
  to `MeasurementText`, the component AP-05 has required since Phase 2.5 and
  which did not exist. Visually identical by design — this was a structure and
  accessibility change, not a visual one — but VoiceOver now reads
  "0.2 metres above MLLW, observed 00:06" as ONE element instead of landing
  on a bare "0.2".
- The score readout deliberately did NOT move to `MeasurementText`: a score is
  derived and dimensionless, and wrapping it would attach a provenance it does
  not have. §5.6 already puts its justification one tap away.

> Anything failing 1, 2 or 4 is a **design-direction** violation, not a lint
> finding — fix it against the direction document, don't just satisfy a gate.
