//
//  AppColors.swift
//  TideWindow
//
//  Every colour in the app. One property per Color Set in
//  Resources/Assets.xcassets/Colors/, generated from PRD §0.3.
//
//  There is no hex literal in this file, and there must be none anywhere else:
//  a Color Set carries its own Light/Dark pair, so a hex in code is a value that
//  cannot adapt (G-12).
//
//  ⚠️ THE SINGLE-ACCENT CONSTRAINT IS STRUCTURAL, NOT ADVISORY.
//  `accent` (amber) is the only accent hue in the app. `success` and `warning`
//  exist but are restricted — see their doc comments. A screen showing two
//  accent hues is a G-14 / FW-18 failure.
//

import SwiftUI

enum AppColors {
    // MARK: - Water

    /// Tide curve stroke, water-level values, NavigationBar tint, links.
    /// Marine cyan-blue: the hue every reader of a nautical chart already reads
    /// as "depth/water level", so the curve needs no legend.
    static let primary = Color("colorPrimary")

    /// Station chips, datum labels, secondary curve fills, segmented control.
    /// Same hue family one step desaturated — hierarchy without a second hue.
    static let secondary = Color("colorSecondary")

    /// Title bars and the top window: deep water, dark in both appearances.
    /// What sits on it goes through `onDeepWater()`.
    static let deep = Color("colorDeep")

    /// The two depths under the tide curve, and the water in a gauge. Flat, as
    /// a nautical chart prints them: a depth zone, not a gradient.
    static let mid = Color("colorMid")
    static let shallow = Color("colorShallow")

    /// Land, in the buff a nautical chart prints it in. Only for what is
    /// ashore: car parks, ramps, paths.
    static let sand = Color("colorSand")

    /// The glass of a gauge that holds amber water. Pale in both appearances,
    /// because its number is dark in both.
    static let glass = Color("colorGlass")

    // MARK: - Surface tiers (see SurfaceTierModifier, which enforces AP-02)

    /// Tier 0 — screen background, pale water. Flat: no shadow, no border, ever.
    static let background = Color("colorBackground")

    /// Tier 1 — spot rows, window cards. Fill + 1pt hairline, never a shadow.
    static let surface = Color("colorSurface")

    /// Tier 1 hairline, dividers, input borders. The hairline IS the Tier 1
    /// separator, which is why Tier 1 never gets a shadow (AP-02).
    static let border = Color("colorBorder")

    // MARK: - The one accent

    /// THE single accent. GO verdict bar, primary CTA, armed-window marker.
    /// The only warm hue in a cold palette, so anything amber is by definition
    /// "the thing to act on". Do not use it for decoration.
    static let accent = Color("colorAccent")

    /// The same amber where it is an area rather than a line or a word: a
    /// button, the Window Band. `accent` has to be dark enough to read on white,
    /// and as a large area on blue that dark amber is brown.
    static let accentFill = Color("colorAccentFill")

    /// Ink for anything sitting ON the accent fill.
    ///
    /// DARK in both appearances, deliberately. `colorAccent` is a deep amber in
    /// light mode and a LIGHT amber in dark mode, so a label that follows the
    /// appearance (`textPrimary`) lands near-white on light amber and measures
    /// **1.75:1** — below WCAG AA's 3.0 for large text, on the app's purchase
    /// button. Found by computing the pair by hand; `contrast-check.sh` did not
    /// cover it, which is now fixed too.
    static let onAccent = Color("colorOnAccent")

    /// Ink for anything sitting on the primary fill. White on the deep blue of
    /// light mode, dark on the light blue of dark mode: `onAccent` is dark in
    /// both, and measured 2.46:1 on the Arm button.
    static let onPrimary = Color("colorOnPrimary")

    // MARK: - Restricted signal colours

    /// System feedback ONLY — save confirmed, sync complete.
    /// **FORBIDDEN in any verdict or ranking context** (AP-01): verdict is
    /// carried by bar length, weight, position and symbol, never by hue.
    static let success = Color("colorSuccess")

    /// Data-trust states ONLY — stale banner, partial-score badge, offline
    /// banner. **FORBIDDEN as a verdict colour** (AP-01).
    static let warning = Color("colorWarning")

    // MARK: - Text

    /// Body text, headlines, all numeric readouts.
    static let textPrimary = Color("colorTextPrimary")

    /// Units, datums, timestamps, captions. Every numeral's unit sits here,
    /// one tier down from the numeral itself.
    static let textSecondary = Color("colorTextSecondary")

    // MARK: - Loading

    /// `TideSkeletonView` baseline. One step off `surface` so the skeleton
    /// reads as "not yet data" rather than as an empty row.
    static let skeleton = Color("colorSkeleton")

    // MARK: - Scrim

    /// Sheet scrim. PRD §0.3 specifies opacity per appearance rather than a
    /// colour pair, so it is expressed here rather than as a Color Set.
    static func overlay(for scheme: ColorScheme) -> Color {
        Color.black.opacity(scheme == .dark ? 0.6 : 0.4)
    }
}
