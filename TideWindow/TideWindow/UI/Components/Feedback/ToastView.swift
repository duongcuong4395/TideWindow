//
//  ToastView.swift
//  TideWindow
//
//  PRD 13.1 and 16.2. Says what just happened and offers the way back.
//

import SwiftUI

struct ToastView: View {
    let message: String
    let action: String
    let perform: () -> Void
    let onExpire: () -> Void

    /// PRD: "Auto-dismiss 4 s".
    static let duration: Duration = .seconds(4)

    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.accessibilitySwitchControlEnabled) private var switchControl

    var body: some View {
        HStack(spacing: Spacing.m) {
            Text(message)
                .font(AppFonts.footnote)
                .foregroundStyle(AppColors.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Button(action, action: perform)
                .font(AppFonts.headline)
                .foregroundStyle(AppColors.accent)
                .frame(minWidth: AppTheme.minimumTapTarget, minHeight: AppTheme.minimumTapTarget)
        }
        .padding(.horizontal, Spacing.l)
        .padding(.vertical, Spacing.xs)
        .background(AppColors.deep, in: .rect(cornerRadius: AppTheme.Radius.card))
        .onDeepWater()
        .padding(.horizontal, Spacing.l)
        .padding(.bottom, Spacing.s)
        .task {
            AccessibilityNotification.Announcement(message).post()
            // Four seconds is not enough to find a button by ear or by switch.
            // It stays there until it is used or another takes its place.
            guard voiceOver == false, switchControl == false else { return }
            try? await Task.sleep(for: Self.duration)
            if Task.isCancelled == false { onExpire() }
        }
    }
}
