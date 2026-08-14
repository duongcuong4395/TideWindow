# Visual Capture — settings
> Captured 2026-08-15 00:12:56 · scheme TideWindow · sim 0839A34D-B46A-4BA9-8EA8-96748C94F513

## Provenance — what is actually in these PNGs (v26.1)
| | |
|---|---|
| Bundle | `com.CuongDD.TideWindow` |
| Launched with | `-screen settings` |
| Frontmost pid | 24887 (asserted after launch, not assumed) |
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
- `.claude/visual/settings/light-default.png`
- `.claude/visual/settings/dark-default.png`
- `.claude/visual/settings/light-ax5.png`   ← Dynamic Type AX5; truncation and overflow live here
- `.claude/visual/settings/dark-ax5.png`

## Then answer, against `.claude/context/design-direction.md`

| # | Question | Verdict |
|---|---|---|
| 1 | Does this look like the **Visual Thesis**, or like the checklist? | **Thesis.** Every control states its consequence in the footer — the 8-hour iOS cap, what Free covers, where the numbers come from. No control leaves the user to discover its limit by hitting it. |
| 2 | Any **Anti-Pattern** visibly violated? (name it) | **No.** AP-01: zero accent on the screen. The only tinted elements are system controls, and after TASK_6.2 they carry the app's own `colorPrimary` rather than iOS blue. |
| 3 | Is the primary action visually dominant without reading labels? | **N/A — no primary action.** A preferences screen; inventing a dominant CTA would be the checklist answer. |
| 4 | Does the **density** match the decision (row height, section gap)? | **Yes.** Standard grouped `List`, four sections, one idea each. |
| 5 | AX5: anything truncated, clipped, or overlapping? | **No.** `ThresholdLabel` stacks label above value at accessibility sizes — verified in the dark-AX5 render, where the stepper wraps below and every footer stays readable. |
| 6 | Dark mode: any element that vanishes or loses contrast? | **No.** Verified in both appearances. The tab selection and 'Restore Purchases' read deep marine (#0B5C7A) in light and light cyan (#4FC3E8) in dark — the palette's own pair, contrast-checked at 7.04:1 and 9.32:1 against the background. |
| 7 | If this is the **Signature Moment**, does it land? If not, is it correctly unremarkable? | **Not the Signature Moment, correctly unremarkable.** The deliberate choice is that R-4.1.2's limit is stated HERE, where the value is set, not only on the paywall where it would read as a sales line. |

## Verdict
STATUS: [x] PASS  [ ] FIX REQUIRED

Written AFTER the final capture.

FIXES:
- TASK_6.2: `AccentColor` shipped EMPTY, so the tab bar, links and back chevron
  rendered in iOS blue — a colour absent from this app's palette — while
  `design-system.md` assigns "NavigationBar tint, links" to `colorPrimary`.
  Populated with both appearances. Found by auditing the asset catalog, not the
  renders: system blue on system chrome looks like a decision until you check
  what the decision was.

> Anything failing 1, 2 or 4 is a **design-direction** violation, not a lint
> finding — fix it against the direction document, don't just satisfy a gate.
