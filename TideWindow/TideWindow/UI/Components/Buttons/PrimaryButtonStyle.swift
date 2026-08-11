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
    var isLoading: Bool = false

    /// H-04. A `ButtonStyle` has no View body of its own to read the
    /// environment from, so the calling View passes its
    /// `@Environment(\.accessibilityReduceMotion)` value in.
    var reduceMotion: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AppFonts.headline)
            .foregroundStyle(AppColors.textPrimary)
            .frame(maxWidth: .infinity, minHeight: AppTheme.minimumTapTarget)
            .padding(.vertical, Spacing.l)
            .background(AppColors.accent)
            .clipShape(.rect(cornerRadius: AppTheme.Radius.button))
            // 0.98, not 0.96: an instrument acknowledges, it does not deform.
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(
                AppMotion.respecting(AppMotion.buttonPress, reduceMotion: reduceMotion),
                value: configuration.isPressed
            )
            .overlay {
                if isLoading {
                    // The one sanctioned spinner (H-07): a submit-button state,
                    // never content loading.
                    ProgressView().tint(AppColors.textPrimary)
                }
            }
            .opacity(isLoading ? 0.6 : 1.0)
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed { HapticFeedback.impact(.light) }
            }
    }
}
