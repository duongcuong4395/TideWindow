# Visual Capture — ruleEditor
> Captured 2026-08-14 18:51:04 · scheme TideWindow · sim 0839A34D-B46A-4BA9-8EA8-96748C94F513

## Provenance — what is actually in these PNGs (v26.1)
| | |
|---|---|
| Bundle | `com.CuongDD.TideWindow` |
| Launched with | `-screen ruleEditor` |
| Frontmost pid | 66725 (asserted after launch, not assumed) |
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
- `.claude/visual/ruleEditor/light-default.png`
- `.claude/visual/ruleEditor/dark-default.png`
- `.claude/visual/ruleEditor/light-ax5.png`   ← Dynamic Type AX5; truncation and overflow live here
- `.claude/visual/ruleEditor/dark-ax5.png`

## Then answer, against `.claude/context/design-direction.md`

| # | Question | Verdict |
|---|---|---|
| 1 | Does this look like the **Visual Thesis**, or like the checklist? | **Thesis.** The live count sits ABOVE the controls, so the screen leads with the consequence rather than the settings — "2 of the next 2 windows pass" is the first thing read. Labels are the user's vocabulary ("Comfortable up to", "Never above"), never the formula's ("gustComfortKnots"). A settings form would have inverted both. |
| 2 | Any **Anti-Pattern** visibly violated? | **No — after a fix.** AP-01: the preview bars were drawn in accent, putting a solid amber slab across the top. DV-02 reserves accent for THE answer, and `WindowRow` tints only the top-ranked `.go` row; twenty accent bars would spend that reservation on a preview. They are now `primary`, the score-track colour. |
| 3 | Is the primary action visually dominant without reading labels? | **Yes — after a fix.** "More conditions" was a full-width `SecondaryButtonStyle` box, making the least important control the largest mass on the screen. It is now a text-plus-chevron disclosure. Save sits in the toolbar where iOS puts it. |
| 4 | Does the **density** match the decision? | **Yes.** One control per row, section gap between weight groups. Sections appear in SCORING-WEIGHT order — stage (0.50), wind (0.30), then height, direction, light/cloud (0.20). Putting the cloud ceiling above the tide stage would teach the wrong model of what moves the score. |
| 5 | AX5: anything truncated, clipped, or overlapping? | **No.** Every `ThresholdStepper` switches to label-above-value; the sheet scrolls; nothing overlaps. The segmented picker's own text does not scale with Dynamic Type — that is `Picker`'s system behaviour, and UX-3 requires the system control rather than a custom one, so it is accepted rather than worked around. |
| 6 | Dark mode: any element that vanishes or loses contrast? | **No.** Preview bars, compass ring and steppers all hold. The faint "any direction" ring is deliberately low-contrast — it represents an ABSENT constraint, and drawing it boldly would assert a preference the user has not made. |
| 7 | If this is the **Signature Moment**, does it land? | **Not the Signature Moment — that is Spot Detail's curve — but it carries §5.6's bridge.** The compass is the whole argument of AC5: a user who knows "it works when it's offshore" does not know offshore is 290°, but they know where the sea is. The live count turns each drag into an immediate answer. |

## Verdict
STATUS: [x] PASS  [ ] FIX REQUIRED

NOTE ON WHAT IS CAPTURED. The `-screen` fixture opens the progressive
disclosure so the compass is visible; the SHIPPING default is collapsed (§5.4),
and `RuleEditorDisclosureTests` fails if that override ever leaks out of
capture mode. Without it, AC5's centrepiece — the one control this feature is
really about — would never appear in any render FW-16 grades.

The fixture spot has only two upcoming windows, so the preview reads "2 of the
next 2". AC5's twenty-window case is covered by unit test, not by these pixels.

FIXES (all applied and re-captured before this verdict was written):
- The preview bars used `accent`, against DV-02's reservation.
- "More conditions" was a full-width primary-sized button.
- `ThresholdStepper` used `.firstTextBaseline`, but a `Stepper` has no text
  baseline — the label hung above its own value and read as two rows.
- The compass drew a definite NORTH preference for a rule with none, because
  the binding was `preferredBearingDegrees ?? 0`. Third instance of this class
  after "cloud under 100%" and the unconstrained height band: an unset
  constraint shown as a real one. It is now a faint full ring, no needle, with
  "Any direction — drag the dial to prefer one" beneath it.
- Rotating each cardinal label to POSITION it also rotated the glyph: E and W
  lay on their sides and S was upside down, on the control whose job is naming
  directions. Counter-rotated.
- The arc was stroked centred on the circle path while the dial used
  `strokeBorder`, so it sat proud of the ring like a detached hat.
- Cardinals sat under the ring band, where a bright accent arc would make them
  unreadable.

> Anything failing 1, 2 or 4 is a **design-direction** violation, not a lint
> finding — fix it against the direction document, don't just satisfy a gate.
