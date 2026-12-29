//
//  PrimaryButtonStyle.swift
//  TideWindow
//
//  The accent-filled CTA. PRD §13.1.
//
//  This carries `colorAccent`, which is the app's only accent hue — so **at most
//  one primary button may be visible per screen**. Two amber fills on one screen
//  burns the single-accent constraint on the app's most-viewed element.
//

import SwiftUI

struct PrimaryButtonStyle: ButtonStyle {

    /// The fill. Defaults to `colorAccent`, which is what §13.1 specifies.
    ///
    /// Overridable because on Spot Detail the accent is SPENT: the Window Band
    /// is a solid accent mass and the vocabulary's binding test for that screen
    /// is that the band must be the brightest element present. An accent-filled
    /// CTA there reproduces the exact failure recorded against the Phase 3.5
    /// prototype — "the band and the Arm CTA as two competing amber masses".
    ///
    /// The button stays FILLED, so UX-3's "primary actions use filled button
    /// style" still holds; only the hue moves. See DV-04.
    var fill: Fill = .accent

    /// A fill comes with the ink that can be read on it.
    enum Fill: CaseIterable {
        case accent, primary

        var color: Color { self == .accent ? AppColors.accentFill : AppColors.primary }
        var ink: Color { self == .accent ? AppColors.onAccent : AppColors.onPrimary }
    }

    /// A custom `ButtonStyle` does NOT get a disabled appearance for free —
    /// `.disabled(true)` blocks the tap and changes nothing visually. Caught by
    /// reading the FW-16 capture of Add Spot step 1, where "Next" was correctly
    /// unresponsive and looked entirely actionable.
    ///
    /// §19.3: disabled contrast is 3.0:1 minimum via opacity 0.38. The button is
    /// already non-interactive, so this only has to make that visible.
    @Environment(\.isEnabled) private var isEnabled

    var isLoading: Bool = false

    /// H-04. A `ButtonStyle` has no View body of its own to read the
    /// environment from, so the calling View passes its
    /// `@Environment(\.accessibilityReduceMotion)` value in.
    var reduceMotion: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AppFonts.headline)
            .foregroundStyle(fill.ink)
            .frame(maxWidth: .infinity, minHeight: AppTheme.minimumTapTarget)
            .padding(.vertical, Spacing.l)
            .background(fill.color)
            .clipShape(.rect(cornerRadius: AppTheme.Radius.button))
            // 0.98, not 0.96: an instrument acknowledges, it does not deform.
            // AC7 (E03-F01): "no bounce or scale animation occurs anywhere in
            // the arm flow" under reduce motion — and the same is right for
            // every other button, so it is fixed at the style.
            //
            // `AppMotion.respecting` alone does NOT satisfy that: it swaps the
            // animation CURVE and the scale still happens, just eased
            // differently. A user who asked for no motion still got a moving
            // button. The value itself has to stop changing.
            .scaleEffect(reduceMotion ? 1.0 : (configuration.isPressed ? 0.98 : 1.0))
            .animation(
                AppMotion.respecting(AppMotion.buttonPress, reduceMotion: reduceMotion),
                value: configuration.isPressed
            )
            .overlay {
                if isLoading {
                    // The one sanctioned spinner (H-07): a submit-button state,
                    // never content loading.
                    ProgressView().tint(fill.ink)
                }
            }
            .opacity(opacity)
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed { HapticFeedback.impact(.light) }
            }
    }

    /// Disabled reads as disabled; loading reads as busy. They are different
    /// states and must not share one value — a user who cannot tell them apart
    /// cannot tell "fill in the form" from "wait".
    private var opacity: Double {
        if isEnabled == false { return 0.38 }
        return isLoading ? 0.6 : 1.0
    }
}
