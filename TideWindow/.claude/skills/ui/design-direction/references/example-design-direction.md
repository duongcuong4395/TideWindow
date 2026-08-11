# Design Direction — Ledger (WORKED EXAMPLE)
> This is a reference example for the design-direction skill, not a real
> project's artifact. It exists so you can see what "specific enough" looks
> like, and it doubles as the passing fixture for
> `scripts/design-direction-check.sh`.
>
> Fictional product: a personal expense tracker for freelancers who reconcile
> once a week and dread it.

## Visual Thesis
A quiet ledger you trust, not a dashboard that performs for you — the app
should feel like the numbers were already correct before you opened it.

## Reference Set
| App | The specific device borrowed | Why it serves the emotional job |
|---|---|---|
| Things 3 | Single-tint discipline: exactly one accent hue; everything else greyscale, with status carried by weight and position | The emotional job is "in control, not supervised". Multiple hues read as the app having opinions about your spending |
| Apple Wallet | Transaction rows with the amount right-aligned on a tabular-figure font, so digits form a vertical column the eye can scan without reading | Weekly reconciliation is a scanning task, not a reading task |
| Overcast | Section headers that are small, uppercase, and low-contrast — present for structure, invisible when you don't need them | Reduces the visual weight of chrome so the numbers dominate |
| ❌ REJECTED — Mint-style dashboards | Donut charts and category colour-coding on the primary screen | Turns reconciliation into an assessment of the user. Charts are a Phase-2 detail view at most, never the landing surface |

## Type & Density Decision
**Type scale**: System text styles, unmodified, with one addition — amounts use
`.monospacedDigit()` on `.body` and `.title3`. Rationale: proportional digits
make columns of currency jitter, which reads as instability in exactly the
place the thesis promises trust. Still Dynamic Type native, so GATE 11 and
UX-3 are satisfied without exception.

**Density**: Compact — row 44pt, section gap 16pt. Rationale: the primary task
is scanning 40–80 transactions in one sitting. Comfortable spacing would push
a typical week below the fold twice over, which converts a scan into a scroll
hunt and undoes the "already correct" feeling.

**Consequence for AppFonts.swift / AppTheme.swift**: TASK_3.4 must generate
`AppFonts.amount` (`.body` + `.monospacedDigit()`) and `AppFonts.amountLarge`
(`.title3` + `.monospacedDigit()`); `AppTheme.rowHeight = 44`,
`AppTheme.sectionGap = 16`. No other spacing tokens deviate from the base grid.

## Signature Moment
**Screen/interaction**: The week-close confirmation — the moment the last
unreconciled transaction is categorised and the week balances.

**What makes it memorable**: The running "unreconciled" count in the header
counts down to zero, then the header itself settles from its alert tint to
plain `.secondary` with a single spring — the interface visibly relaxing. No
confetti, no modal, no badge. The reward is the absence of the thing that was
nagging.

**What it costs**: One bespoke `WeekCloseHeader` component used exactly once,
which GATE 8 ("every UI pattern used ≥2 times must be in the catalog") would
otherwise flag for extraction, and Phase 6's TASK_6.1 "extract repeated UI"
sweep would otherwise genericise. **Recorded exception: `WeekCloseHeader` is
intentionally single-use and must not be merged into `SectionHeader`.**

**Everything else is deliberately unremarkable.**

## Anti-Patterns
- No gradient fills anywhere, including buttons and headers. Flat single accent only. (from: Things 3 single-tint discipline)
- No more than one accent hue in the entire app. Category is communicated by SF Symbol + label, never by colour alone. (from: single-tint discipline + colour-blind users can't parse category-by-hue)
- No celebration animation outside the week-close moment — no confetti, no particle bursts, no success modals on ordinary saves. (from: Signature Moment budget; a celebration on every save makes the one that matters invisible)
- No charts on any primary or landing screen. Charts live behind an explicit "Insights" navigation push. (from: ❌ REJECTED Mint-style dashboards)
- No custom navigation transitions. System `NavigationStack` push and system sheet presentation only. (from: HIG anchor 1 + "already correct before you opened it" — bespoke motion draws attention to the app rather than the data)
- No decorative dividers between rows. Separation is the 16pt section gap and the header's low-contrast label. (from: Overcast chrome restraint)
- No empty-state illustration larger than a 56pt SF Symbol. (from: density = compact; a full-bleed illustration in a scanning app is a wall to scroll past every Monday)

## HIG Anchors
| Topic | URL | The rule taken |
|---|---|---|
| Navigation bars | https://developer.apple.com/design/human-interface-guidelines/navigation-bars | Large title on the root scanning screen, collapsing to inline on scroll — settles the header treatment instead of inventing one |
| Lists and tables | https://developer.apple.com/design/human-interface-guidelines/lists-and-tables | Use inset grouped style for content that has section identity; plain for a continuous feed. Weekly grouping ⇒ inset grouped |
| Typography | https://developer.apple.com/design/human-interface-guidelines/typography | Prefer built-in text styles so text responds to Dynamic Type; apply `monospacedDigit` as a modifier rather than switching face |
| Color | https://developer.apple.com/design/human-interface-guidelines/color | Don't rely on colour alone to convey information — directly justifies the "category by symbol, not hue" anti-pattern |

## Decision Log
> Appended during the build whenever a UI decision is made that the PRD does
> not answer. Each entry: date · screen · decision · which section above
> justified it.

- 2026-07-27 · TransactionRow · merchant name truncates with `.tail`, amount never truncates and never wraps · (Type & Density: the amount column is the scan target; losing a digit is worse than losing a word)
