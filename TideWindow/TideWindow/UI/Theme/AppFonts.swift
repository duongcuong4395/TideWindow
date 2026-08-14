//
//  AppFonts.swift
//  TideWindow
//
//  Typography. Generated from the design direction's "Consequence for
//  AppFonts.swift / AppTheme.swift" block, which derives from PRD §0.5.4 + §15.3.
//
//  Named Dynamic Type text styles ONLY. A fixed pt size is forbidden everywhere
//  in this codebase — it is the single fastest way to break AX5 (§19.2).
//
//  Semibold rather than Bold for headings: an instrument label should be
//  unambiguous, not loud, and Bold at .largeTitle blooms on the dark base at the
//  20% screen brightness this app is actually used at.
//

import SwiftUI

enum AppFonts {
    // MARK: - Headings (SF Pro Display, Semibold, tight tracking)

    /// Windows tab header. Tracking −0.4 keeps long spot and station names on
    /// one line before truncation.
    static let largeTitle = Font.largeTitle.weight(.semibold)
    static let largeTitleTracking: CGFloat = -0.4

    /// Spot name on detail.
    static let title2 = Font.title2.weight(.semibold)
    static let title2Tracking: CGFloat = -0.2

    /// Spot name in a row, verdict label for `.go`.
    static let headline = Font.headline.weight(.semibold)

    // MARK: - Body (SF Pro Text, Regular)

    /// Rationale strings — "Falling tide, gust 9 kt from NW". Regular, not
    /// Medium: Medium body next to Semibold headings flattens the hierarchy to
    /// a single perceived weight.
    static let body = Font.body
    /// Window time range; verdict label for `.marginal` / `.skip`.
    static let subheadline = Font.subheadline
    /// Units, datum, station ID.
    static let footnote = Font.footnote
    /// Observation timestamp.
    static let caption = Font.caption
    /// Attribution line.
    static let caption2 = Font.caption2

    // MARK: - Numerals

    /// **Mandatory for every value that ticks or sits in a column** (AP-07):
    /// countdowns, scrub readouts, scores, heights, wind and gust speeds, cloud
    /// percentages.
    ///
    /// Without tabular figures the Live Activity countdown and the scrub readout
    /// shift horizontally once per second. That jitter is the most common tell
    /// of an amateur instrument UI and it is visible at a glance on the Lock
    /// Screen — which is the one surface this app is judged on.
    ///
    /// SF Pro Rounded is forbidden: it reads consumer-friendly, contradicting
    /// the clinical-precise register, and cannot deliver tabular figures.
    static func numeric(_ base: Font) -> Font {
        base.monospacedDigit()
    }

    /// Numeric readouts inside cards — the common case.
    static let numericCallout = Font.callout.monospacedDigit()
    /// Large live readouts: the Live Activity countdown, the scrub value.
    static let numericTitle2 = Font.title2.monospacedDigit().weight(.semibold)

    // MARK: - Symbols

    /// ONE SF Symbol weight app-wide. Mixing weights across screens is a G-14
    /// failure. The only sanctioned variation is `.fill` vs outline for
    /// active-vs-inactive state, at this same weight.
    static let symbolWeight: Font.Weight = .medium
}

extension View {
    /// Applies a heading style together with its tracking, so the pair cannot
    /// drift apart at a call site.
    func appLargeTitle() -> some View {
        font(AppFonts.largeTitle).tracking(AppFonts.largeTitleTracking)
    }

    func appTitle2() -> some View {
        font(AppFonts.title2).tracking(AppFonts.title2Tracking)
    }
}

/// Placeholder heights for skeleton rows.
///
/// A skeleton has no text to measure, so it needs a number — and a literal at
/// the call site is exactly what FW-11 exists to stop. These are Dynamic-Type
/// aware: `UIFont`'s preferred metrics move with the user's setting, so the
/// skeleton keeps matching the content it stands in for instead of reflowing
/// the moment real text arrives at AX3.
enum AppFontMetrics {
    static var headlineHeight: CGFloat {
        UIFont.preferredFont(forTextStyle: .headline).lineHeight
    }

    static var footnoteHeight: CGFloat {
        UIFont.preferredFont(forTextStyle: .footnote).lineHeight
    }

    /// The rule editor's skeleton is rows of body-height controls. Using
    /// `headlineHeight` would make the placeholder taller than the content it
    /// stands in for, which is the exact defect the four-state pattern's
    /// "skeleton matches real content shape" rule exists to prevent.
    static var bodyHeight: CGFloat {
        UIFont.preferredFont(forTextStyle: .body).lineHeight
    }
}
