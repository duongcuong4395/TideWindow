//
//  SecondaryButtonStyle.swift
//  TideWindow
//
//  Surface fill + hairline, never a shadow (AP-02). PRD §13.1.
//
//  There is deliberately no DestructiveButtonStyle. §13.1 lists two styles, and
//  the app's only destructive action — deleting a spot — lives behind a
//  `.confirmationDialog`, whose destructive role the system styles for us. A
//  third style would introduce a second accent hue and would fail GATE 8's
//  "used at least twice" test on its first day.
//

import SwiftUI

struct SecondaryButtonStyle: ButtonStyle {
    /// Same reason as PrimaryButtonStyle: a custom ButtonStyle gets no disabled
    /// appearance for free (§19.3).
    @Environment(\.isEnabled) private var isEnabled

    var reduceMotion: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AppFonts.headline)
            .foregroundStyle(AppColors.textPrimary)
            .frame(maxWidth: .infinity, minHeight: AppTheme.minimumTapTarget)
            .padding(.vertical, Spacing.l)
            .surfaceTier(.raised)
            .opacity(isEnabled ? 1.0 : 0.38)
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
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed { HapticFeedback.impact(.light) }
            }
    }
}
