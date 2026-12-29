//
//  AppTheme.swift
//  TideWindow
//
//  Spacing, radius and the surface-tier model. Values come from the design
//  direction's density decision (compact — row 64pt, section gap 24pt) and from
//  PRD §0.5.6.
//

import SwiftUI

enum Spacing {
    /// Gap between a numeral and its unit label.
    static let xs: CGFloat = 4
    static let s: CGFloat = 8
    /// Gap between stacked numeral rows.
    static let m: CGFloat = 12
    /// Card internal padding.
    static let l: CGFloat = 16
    /// Section gap — also the day boundary in the Windows list.
    static let xl: CGFloat = 24
    static let xxl: CGFloat = 32
}

enum AppTheme {
    /// Density: **compact**. A **minimum**, never a fixed height — §19.2
    /// forbids a fixed height on any container holding text, because the row
    /// must grow at AX1 and above rather than truncate.
    static let rowHeight: CGFloat = 64

    /// Section gap. The Windows list has no filled header bars; a day boundary
    /// is this gap plus a `.footnote` date in `textSecondary`.
    static let sectionGap: CGFloat = Spacing.xl

    enum Radius {
        /// Tier 1 cards and rows.
        static let card: CGFloat = 12
        static let button: CGFloat = 12
    }

    /// Tier 1 hairline width.
    static let hairline: CGFloat = 1

    /// The tide curve stroke: the surface of the water drawn under it.
    static let curveStroke: CGFloat = 2.5

    /// The Window Band's fill, drawn UNDER the tide curve.
    ///
    /// Raised twice against renders, not guessed. At 0.30 and again at 0.55 the
    /// solid-accent
    /// Arm CTA was still plainly the most saturated thing on screen, which
    /// INVERTS the vocabulary's binding test for this screen ("the Window Band
    /// must be the brightest element present").
    ///
    /// 0.85 makes the band a solid accent MASS rather than a tint. The 1.5pt
    /// stroke survives it because the stroke is `colorPrimary` — teal on amber
    /// is a hue contrast, not a tone contrast, so R-4's "swamps the stroke"
    /// failure does not return with opacity. R-4 was about the band's SHAPE (a
    /// full-height column), which is fixed separately in TideCurveCanvas.
    ///
    /// Not opaque: the band's top edge is the water surface and the 1.5pt
    /// `colorPrimary` stroke has to stay legible along it. Rejection R-4 was an
    /// opaque full-height column that "swamps the 1.5pt stroke and stops reading
    /// as water level" — the stroke surviving the fill is the whole fix.
    ///
    /// Opaque since the water around it is blue: anything less turned it brown.
    /// The stroke is drawn after it and stays on top.
    static let bandFillOpacity: Double = 1

    /// The published extremes marked on the curve (§5.4 teaching moment).
    static let extremeMarkerRadius: CGFloat = 3

    /// The scrub rule. Faint by design: it marks a position, it is not content.
    static let scrubRuleOpacity: Double = 0.5

    /// The chart's height. The vocabulary's binding test for this screen is that
    /// the Window Band is the brightest element present, and a chart shorter
    /// than this loses to the readouts and the CTA beneath it.
    /// E04-F01's compass. Sized so the 5° detents are distinguishable under a
    /// thumb: at a smaller diameter adjacent detents fall inside one finger,
    /// and the haptic fires for movements the user cannot aim.
    /// E01-F01 step 1's map floor. Below this a map is not tappable with any
    /// precision, and at AX5 an unconstrained map collapses to nothing at all.
    static let minimumMapHeight: CGFloat = 220

    static let compassDiameter: CGFloat = 200
    static let compassArcWidth: CGFloat = 10

    static let curveHeight: CGFloat = 220

    /// The shared horizontal score track. 2pt, from the design vocabulary's
    /// Density section — and the floor exists because R-2 rejected a 4pt x 52pt
    /// VERTICAL gauge that rendered 82 and 74 as visually identical. A
    /// horizontal track encodes score as LENGTH, where 2pt of thickness costs
    /// nothing; a vertical one encodes it as height, where thinness destroys it.
    static let scoreTrackHeight: CGFloat = 5

    /// Minimum interactive target on every control, including the scrub handle
    /// and the compass arc.
    static let minimumTapTarget: CGFloat = 44
}

// MARK: - Surface tiers

/// Three heights, one of them in two colours. PRD §0.5.6 row 1, anchored to HIG-02: in Dark Mode the
/// system conveys elevation with lighter background values because drop shadows
/// are less effective, and this app's core screen is a ranked list of cards
/// where "this card is above the background" is load-bearing information.
enum SurfaceTier {
    /// Flat. No shadow, no border.
    case base
    /// Fill + hairline, radius 12. **Never a shadow.**
    case raised
    /// As `raised`, in chart buff: what is on land.
    case shore
    /// Material + shadow. **Never a border.** Sheets, context-menu previews,
    /// the Live Activity container.
    case floating
}

/// Applies a tier, and makes AP-02 ("no surface carries both a border and a
/// shadow") **unrepresentable** rather than merely discouraged.
///
/// This is the only sanctioned way to style a surface. Writing
/// `.background(...)` plus `.shadow(...)` by hand at a call site is how the
/// three-tier hierarchy erodes — every card starts looking like a modal, which
/// is exactly the failure AP-02 names.
struct SurfaceTierModifier: ViewModifier {
    let tier: SurfaceTier

    func body(content: Content) -> some View {
        switch tier {
        case .base:
            content.background(AppColors.background)

        case .raised, .shore:
            content
                .background(tier == .shore ? AppColors.sand : AppColors.surface)
                .clipShape(.rect(cornerRadius: AppTheme.Radius.card))
                .overlay {
                    RoundedRectangle(cornerRadius: AppTheme.Radius.card)
                        .strokeBorder(AppColors.border, lineWidth: AppTheme.hairline)
                }
            // No shadow. Not an omission — see AP-02.

        case .floating:
            content
                .background(.ultraThinMaterial)
                .clipShape(.rect(cornerRadius: AppTheme.Radius.card))
                .shadow(color: .black.opacity(0.25), radius: 16, y: 4)
            // No border. Also not an omission.
        }
    }
}

extension View {
    func surfaceTier(_ tier: SurfaceTier) -> some View {
        modifier(SurfaceTierModifier(tier: tier))
    }
}
