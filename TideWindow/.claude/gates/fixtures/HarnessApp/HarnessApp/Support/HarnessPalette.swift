import SwiftUI
import UIKit

/// Colours for the fixture, with their measured WCAG contrast ratios recorded.
///
/// Every literal here carries a `// DESIGN:` sanction because `ci-checks.sh`
/// FW-11 flags raw `Color(red:…)` construction, and this fixture must trip
/// exactly one gate per screen. A fixture that fails four gates at once cannot
/// tell you which mechanism did the failing.
///
/// Ratios are against `pageBackground` (pure white, relative luminance 1.0),
/// computed with the WCAG 2.1 formula (L + 0.05) / (L' + 0.05).
enum HarnessPalette {
    // ── Adaptive, for the control screen ────────────────────────────────────
    // `CleanScreen` uses these so it actually responds to dark mode.
    //
    // The first draft used the fixed values below everywhere, and FW-16's
    // four-render matrix came back with `light-default.png` and
    // `dark-default.png` byte-identical — same MD5 — while the script still
    // printed "✅ 4 captures". A screen that ignores dark mode is a real and
    // common defect, and the gate could not see it. Recorded in the README.
    static let adaptiveBackground = Color(uiColor: .systemBackground)
    static let adaptiveText = Color(uiColor: .label)
    static let adaptiveSecondaryText = Color(uiColor: .secondaryLabel)

    // ── Fixed, for the defect screens ───────────────────────────────────────
    // Contrast defects need deterministic values, so these do not adapt.

    /// Pure white. Every ratio below is measured against this.
    static let pageBackground = Color.white

    /// #111111 on white ≈ 18.9:1. Comfortably over AA's 4.5:1 for body text.
    static let textPrimary = Color(red: 17 / 255, green: 17 / 255, blue: 17 / 255) // DESIGN: fixture control value, ratio must stay above AA

    /// #595959 on white ≈ 7.0:1.
    ///
    /// This was #767676 (≈4.54:1) in the first draft — nominally passing, since
    /// WCAG AA asks for 4.5:1. The audit rejected it anyway, with
    /// `"Contrast nearly passed"`. Measured on iOS 26.2: the `.contrast` audit
    /// has a *warning band* just above the WCAG threshold and reports a
    /// near-miss as an issue.
    ///
    /// That is worth knowing before FW-6 goes live: a palette that clears AA on
    /// paper — which is all `scripts/contrast-check.sh` can tell you — can still
    /// be flagged at runtime. Backing off to 7:1 keeps the control clean.
    static let textSecondary = Color(red: 89 / 255, green: 89 / 255, blue: 89 / 255) // DESIGN: fixture control value, clear of the audit warning band

    /// #818181 on white ≈ 3.90:1 — **below** AA's 4.5:1 for normal text.
    /// This is the planted defect `LowContrastScreen` exists to expose.
    static let insufficientText = Color(red: 129 / 255, green: 129 / 255, blue: 129 / 255) // DESIGN: planted contrast defect, intentionally below WCAG AA

    static let errorBackground = Color(red: 120 / 255, green: 0 / 255, blue: 0 / 255) // DESIGN: unknown-route screen must be visually unmistakable
    static let errorForeground = Color.white
}

/// Sizes the gates measure. Named so a violation reads as a decision.
enum HarnessMetrics {
    /// Apple's HIG minimum interactive dimension, and what FW-12 enforces.
    ///
    /// There is deliberately no `undersizedTapTarget` counterpart here:
    /// `SmallTargetScreen` writes its 30pt violation as a literal, because the
    /// static FW-12 check scans for numeric dimensions and cannot see through
    /// a named constant.
    static let minimumTapTarget: CGFloat = 44

    static let stackSpacing: CGFloat = 16
}
