# Visual Capture — addSpot
> Captured 2026-08-15 10:14:56 · scheme TideWindow · sim 0839A34D-B46A-4BA9-8EA8-96748C94F513

## Provenance — what is actually in these PNGs (v26.1)
| | |
|---|---|
| Bundle | `com.CuongDD.TideWindow` |
| Launched with | `-screen addSpot` |
| Frontmost pid | 42532 (asserted after launch, not assumed) |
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
- `.claude/visual/addSpot/light-default.png`
- `.claude/visual/addSpot/dark-default.png`
- `.claude/visual/addSpot/light-ax5.png`   ← Dynamic Type AX5; truncation and overflow live here
- `.claude/visual/addSpot/dark-ax5.png`

## Then answer, against `.claude/context/design-direction.md`

| # | Question | Verdict |
|---|---|---|
| 1 | Does this look like the **Visual Thesis**, or like the checklist? | **Thesis.** Step 1 asks a question in the user's words — "Where do you fish?" — and answers it with a map, not a form. Three dots say the setup is short (§22: shown so the user knows it ends, not to manufacture momentum). |
| 2 | Any **Anti-Pattern** visibly violated? (name it) | **No.** The map pin is `colorPrimary`, NOT accent: a pin is a location, not an action, and the accent budget on this screen belongs to the CTA. AP-03: the map is a control, not a decorative backdrop behind data. |
| 3 | Is the primary action visually dominant without reading labels? | **Yes.** One filled CTA, pinned. Disabled until a pin exists, which is honest rather than inviting a failed tap. |
| 4 | Does the **density** match the decision (row height, section gap)? | **Yes.** Headline, two fields, map, CTA — four things, one decision. |
| 5 | AX5: anything truncated, clipped, or overlapping? | **No — after two fixes, both found here.** At AX5 the map (step 1's ENTIRE interaction) collapsed to zero height and vanished: it was sized `maxHeight: .infinity`, so expanded text left nothing over, and the screen said "Tap the map" with no map on it. It now has a `minimumMapHeight` floor and step 1 scrolls like steps 2 and 3 already did. That exposed a second defect — the pinned CTA had no background, so the scrolled note rendered superimposed on "Next". Both re-captured and re-read. |
| 6 | Dark mode: any element that vanishes or loses contrast? | **No.** Verified in dark: fields, map and the pinned bar all hold; the disabled CTA reads as disabled rather than as an error. |
| 7 | If this is the **Signature Moment**, does it land? If not, is it correctly unremarkable? | **Not the Signature Moment.** It is the door to the app's data. The one deliberate touch is AC5's inline footnote — location denied is stated in a `.footnote`, never an alert, and search plus manual placement keep working. |

## Verdict
STATUS: [x] PASS  [ ] FIX REQUIRED

FIXES:
- AX5: the map collapsed to zero height and disappeared. `minimumMapHeight`
  floor + step 1 now scrolls.
- The pinned CTA had no background; scrolled text rendered through it. `.bar`.
- The step caption is dropped at accessibility sizes — the headline already asks
  the question, and it was the redundant line consuming the map's space.

> Anything failing 1, 2 or 4 is a **design-direction** violation, not a lint
> finding — fix it against the direction document, don't just satisfy a gate.
