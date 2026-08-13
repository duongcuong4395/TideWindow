# RTL verification — windows (E02-F02 AC12)

> One-off capture, 2026-08-12. `ui-visual-capture.sh` has no RTL axis, so this
> was taken directly:
>
>     xcrun simctl launch <udid> com.CuongDD.TideWindow -screen windows \
>       -AppleTextDirection YES -NSForceRightToLeftWritingDirection YES \
>       -AppleLanguages "(ar)"
>
> Layout direction is forced; the STRINGS stay English because no Arabic
> localization exists yet. AC12 is a LAYOUT contract, and layout is what this
> verifies. A real `ar` localization pass belongs to Phase 6.

## AC12 clause by clause, read off `light-rtl.png`

| Clause | Verdict |
|---|---|
| "the score bar fills from right to left" | **PASS.** Rows 2, 4 and 5 show the filled segment anchored at the RIGHT edge with the unfilled remainder to its left — the mirror image of the LTR render. SwiftUI mirrored `ZStack(alignment: .leading)` correctly, so the encoding survives the flip rather than pointing the wrong way. |
| "the verdict label and spot name lead from the right" | **PASS.** Spot names are right-aligned and read first; the time range has moved to the left edge. The `AnyLayout(HStackLayout)` header mirrors as a unit. |
| "wind bearing is described textually in the localized compass vocabulary rather than by an unmirrored arrow glyph" | **PASS.** "gust 9 kt from NW" — no glyph anywhere on the row. This is the clause that would have been silently wrong with an arrow: an unmirrored arrow under RTL points at the opposite compass bearing, which is a WRONG ANSWER, not a layout artefact. Designing it as text (`WindowsViewModel.compass`) is why there is nothing to get wrong here. |
| "all monospaced numerals remain left-to-right within their own runs per Unicode bidi rules" | **PASS.** "09:42–12:06" and "17:06–19:06" read left-to-right inside a right-to-left row, and the en-dash sits between them rather than being reordered. |
| Day header | **PASS.** "Thursday, 6 August" leads from the right. |
| Attribution | **PASS.** Right-aligned, unbroken. |

## Verdict
STATUS: [x] PASS — AC12 satisfied on the layout contract.

No code change was needed. Worth recording WHY: the two things that usually
break under RTL — a directional glyph and a hard-coded `.leading`/`.trailing`
pair — were avoided at design time. The compass is text by AC12's own
instruction, and the row uses layout containers that mirror themselves.

## Not covered here
- Arabic STRINGS (no `ar` localization exists yet) — Phase 6.
- RTL at AX5. The LTR AX5 renders drove the `AnyLayout` fix; the RTL AX5
  combination has not been seen.
