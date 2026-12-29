//
//  ArmPrompts.swift
//  TideWindow
//
//  E03-F01 AC4 (replace dialog) and AC5 (notification pre-prompt).
//
//  Extracted into a `ViewModifier` for the same concrete reason `ScenePersistence`
//  was in Add Spot: with three presentation modifiers inline, `SpotDetailView`'s
//  body exceeds the Swift type checker's budget. It also means the arm prompts
//  attach to whatever screen hosts the CTA, which matters because §15.4 puts the
//  CTA on Spot Detail today and E03-F02's widget flow may want it elsewhere.
//

import SwiftUI

extension View {
    func armPrompts(arm: ArmWindowViewModel?, onPaywall: @escaping () -> Void) -> some View {
        modifier(ArmPrompts(arm: arm, onPaywall: onPaywall))
    }
}

private struct ArmPrompts: ViewModifier {
    let arm: ArmWindowViewModel?
    let onPaywall: () -> Void

    func body(content: Content) -> some View {
        content
            // AC4: a `.confirmationDialog`, per the AC's own wording. Not an
            // alert — §16.5 says this app ships no `.alert` at all, and the
            // choice here is between two actions rather than an interruption.
            .confirmationDialog(
                String(localized: "arm.replace.title"),
                isPresented: .constant(isReplacePrompt),
                titleVisibility: .visible
            ) {
                if case .replaceArmed(let existingSpotName, let incoming) = arm?.prompt {
                    Button(String(localized: "arm.replace.confirm")) {
                        Task { await arm?.confirmReplace(incoming: incoming) }
                    }
                    // AC4 names the other spot in the KEEP action, so the user
                    // is choosing between two named windows rather than between
                    // "OK" and "Cancel".
                    Button(
                        String(format: String(localized: "arm.replace.keep"), existingSpotName),
                        role: .cancel
                    ) {
                        arm?.dismissPrompt()
                    }
                }
            }
            .sheet(isPresented: .constant(isPrePrompt)) {
                if case .notificationPrePrompt(let incoming) = arm?.prompt {
                    NotificationPrePromptSheet(
                        leadMinutes: arm?.leadMinutes ?? ArmWindowViewModel.defaultLeadMinutes,
                        onAllow: { Task { await arm?.proceedAfterPrePrompt(incoming: incoming, allow: true) } },
                        onNotNow: { Task { await arm?.proceedAfterPrePrompt(incoming: incoming, allow: false) } }
                    )
                }
            }
            .onChange(of: isPaywall) { _, showing in
                if showing {
                    arm?.dismissPrompt()
                    onPaywall()
                }
            }
    }

    private var isReplacePrompt: Bool {
        if case .replaceArmed = arm?.prompt { return true }
        return false
    }

    private var isPrePrompt: Bool {
        if case .notificationPrePrompt = arm?.prompt { return true }
        return false
    }

    private var isPaywall: Bool {
        arm?.prompt == .paywall
    }
}

/// AC5, whose copy is specified verbatim in the PRD.
///
/// It exists because the system prompt is ONE-SHOT: a denial can never be
/// re-requested in-app. Spending it without first explaining what the single
/// alert is for is how apps end up permanently unable to send the one
/// notification the user actually wanted.
struct NotificationPrePromptSheet: View {
    let leadMinutes: Int
    let onAllow: () -> Void
    let onNotNow: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                Text(String(localized: "arm.preprompt.headline"))
                    .font(AppFonts.headline)
                    .foregroundStyle(AppColors.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                Text(String(format: String(localized: "arm.preprompt.body"), leadMinutes))
                    .font(AppFonts.body)
                    .foregroundStyle(AppColors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(spacing: Spacing.s) {
                    Button(String(localized: "arm.preprompt.allow")) {
                        HapticFeedback.impact(.light)
                        dismiss()
                        onAllow()
                    }
                    .buttonStyle(PrimaryButtonStyle(reduceMotion: reduceMotion))

                    Button(String(localized: "arm.preprompt.not_now")) {
                        dismiss()
                        onNotNow()
                    }
                    .buttonStyle(SecondaryButtonStyle(reduceMotion: reduceMotion))
                }
            }
            .padding(Spacing.l)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        // Both detents, and a ScrollView: the outcome prompt taught this lesson
        // at AX5, where a fixed sheet pushed its own headline off the top and
        // clipped the decline affordance off the bottom.
        .adaptiveDetents([.medium, .large], dynamicTypeSize: dynamicTypeSize)
        .presentationDragIndicator(.visible)
        .background(AppColors.background)
    }
}
