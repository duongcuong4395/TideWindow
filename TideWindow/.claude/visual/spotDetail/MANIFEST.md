# Visual Capture — spotDetail
> Captured 2026-08-13 18:53:38 · scheme TideWindow · sim 0839A34D-B46A-4BA9-8EA8-96748C94F513

## Provenance — what is actually in these PNGs (v26.1)
| | |
|---|---|
| Bundle | `com.CuongDD.TideWindow` |
| Launched with | `-screen spotDetail` |
| Frontmost pid | 20234 (asserted after launch, not assumed) |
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
| 1 | Does this look like the **Visual Thesis**, or like the checklist? | **Thesis.** A tide curve with the window drawn as water beneath it, station provenance inline, no gradient fill. The checklist answer here is a weather-app area chart with a gradient under the whole curve — AP-03 names that specifically, and this is visibly not it. |
| 2 | Any **Anti-Pattern** visibly violated? | **No.** AP-03 (gradient fill) — the ONLY filled region is the window itself. AP-05 (numeral without provenance) — station, id, datum and distance are inline in the header, one line above the height. R-3 (score numeral dominant) — the score is a readout among readouts at the same type scale. R-4 (band as a full-height column) — **fixed here**: the band is clipped under the curve. |
| 3 | Is the primary action visually dominant without reading labels? | **The BAND is, which is what this screen requires.** The vocabulary's binding test is "the Window Band must be the brightest element present", not the CTA. Exactly one amber mass is on screen; the Arm CTA is filled in `colorPrimary`, so it reads as a control that belongs to the chart rather than a second accent. Getting here took three renders — see below. |
| 4 | Does the **density** match the decision? | **Yes.** 220pt chart, 16pt margins, readouts on the 4pt grid. The chart plus readouts occupy the upper two-thirds, which is what makes the band dominant; the space below is where §15.4's Tier 2 content (factor breakdown, access points) lands on scroll. |
| 5 | AX5: anything truncated, clipped, or overlapping? | **Not now — three defects, all fixed.** The readouts truncated to "… m…" and "… sc…", deleting the height and the score — the two numbers the screen exists to show. The title collided with the back button. The one-time caption clipped. Fixed with an `AnyLayout` H→V switch, `fixedSize` on the value/unit pairs, and a `ScrollView`. |
| 6 | Dark mode: any element that vanishes or loses contrast? | **No.** The curve lifts to a brighter cyan and the band to a warmer amber; the two stay clearly distinct hues, so the band still reads as water under a surface line rather than as a block behind it. The CTA remains legible and still does not compete for the accent. |
| 7 | If this is the **Signature Moment**, does it land? | **Yes — this IS the Signature Moment**, and the band is unambiguously the brightest, largest and most saturated element. Its top edge is the water surface, so the shape carries the same information as the stroke instead of covering it. That was the whole substance of rejection R-4. |

## Three renders to get Q3 right, recorded because the wrong lever looked right

R-4 was the easy half. The vocabulary ALSO recorded that SpotDetail/A rendered
"the band and the Arm CTA as two competing amber masses", and fixing that took
three attempts, each judged against pixels:

1. **Band at 0.30 opacity** — the solid-accent CTA was plainly the brightest
   thing on screen. Binding test failed.
2. **Band raised to 0.55** — better, still a tint against a fully saturated
   button. Binding test still failed.
3. **Band raised to 0.85** — and this made it WORSE in the exact way the
   vocabulary warned about: the band and the CTA became the same solid amber,
   i.e. two competing masses, literally the recorded failure.

Opacity was the wrong lever the whole time. The fix is the HUE: the accent on
this screen belongs to the Window Band, so the Arm CTA is filled in
`colorPrimary` instead. It stays a filled primary action (UX-3 satisfied) and
stops being a second accent mass (vocabulary satisfied). Recorded as DV-04.

Worth keeping: **the third attempt was a regression that only the render could
show.** Each opacity step was individually defensible reasoning toward the
stated goal, and the goal was reachable only by changing a different property.

## Verdict
STATUS: [x] PASS  [ ] FIX REQUIRED
FIXES:
- All defects found in this pass are fixed in this commit.
- Carried: the screen has no Tier 2 content yet (factor breakdown, access
  points) — those are F-005/F-006 scope, and the lower area is deliberately
  left for them.
- Carried: the scrubber is implemented and reachable, but these captures show
  it at its default position (now). A scrubbed-state render belongs with
  F-006's linked-readout work.

> Anything failing 1, 2 or 4 is a **design-direction** violation, not a lint
> finding — fix it against the direction document, don't just satisfy a gate.
