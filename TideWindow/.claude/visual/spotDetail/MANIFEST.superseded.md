# Visual Capture — spotDetail
> Captured 2026-08-13 20:12:24 · scheme TideWindow · sim 0839A34D-B46A-4BA9-8EA8-96748C94F513

## Provenance — what is actually in these PNGs (v26.1)
| | |
|---|---|
| Bundle | `com.CuongDD.TideWindow` |
| Launched with | `-screen spotDetail` |
| Frontmost pid | 49338 (asserted after launch, not assumed) |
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
| 1 | Does this look like the **Visual Thesis**, or like the checklist? | **Thesis.** Curve with the window drawn as water beneath it, provenance inline, no gradient fill. The new "Getting there" section reads as a datasheet — kind, name, distance — not as a map card, which is the checklist answer. |
| 2 | Any **Anti-Pattern** visibly violated? | **No.** AP-03 (gradient) — the only filled region is the window. AP-05 (numeral without provenance) — station/id/datum inline; access distances carry their unit; the section carries its ODbL line. R-3 (score dominant) — score is a readout among readouts. R-4 (band as column) — fixed, band is clipped under the curve. |
| 3 | Is the primary action visually dominant without reading labels? | **The BAND is, which this screen requires.** One amber mass; the Arm CTA is filled in `colorPrimary` (DV-04). Adding the access section BELOW the CTA did not disturb that — the chart still owns the upper two-thirds. |
| 4 | Does the **density** match the decision? | **Yes.** Access rows at ≥44pt with the `sectionGap` above the section heading. The four rows fill the space §15.4 reserved for Tier 2, which was deliberately empty in the previous capture. |
| 5 | AX5: anything truncated, clipped, or overlapping? | **No.** Header, station line and readouts all wrap; nothing clipped; the access section moves below the fold and is reachable by scroll, which is what Tier 2 means. The access rows carry the same `AnyLayout` H→V switch as the readouts. |
| 6 | Dark mode: any element that vanishes or loses contrast? | **No.** Curve lifts to cyan, band to a warmer amber, access symbols and distances hold against the near-black. |
| 7 | If this is the **Signature Moment**, does it land? | **Yes.** The band remains the brightest, largest and most saturated element even with a populated section beneath it. |

## What is NOT verified here, stated plainly

**AC5's ODbL attribution is below the fold in all four captures.** The fixture
supplies four access points, which pushes the `© OpenStreetMap contributors,
ODbL` line past the bottom of every render. So this pass does NOT visually
confirm it.

What IS established: the line sits OUTSIDE the state switch in
`AccessPointSection`, so it renders in the loaded, empty and error states alike;
and `AccessPointsViewModelTests` asserts every loaded point carries the
attribution string. That is a structural argument plus a data-level test — it is
not a render, and this file does not pretend otherwise.

To close it: a scrolled capture, or a capture with the section in its empty
state. Recommended at Phase 6 alongside the RTL sweep.

## Verdict
STATUS: [x] PASS  [ ] FIX REQUIRED
FIXES:
- No defects found in this pass — the first time that has been true on this
  screen. The previous pass's five fixes (R-4 band, DV-04 hue, fixture station
  binding, fixture id, AX5 truncation) all hold with the new section added.
- Carried: AC5's attribution is not visually verified (above).
- Carried: the scrubber renders at its default position in these captures; a
  scrubbed-state render belongs with F-006's linked-readout work.

> Anything failing 1, 2 or 4 is a **design-direction** violation, not a lint
> finding — fix it against the direction document, don't just satisfy a gate.
