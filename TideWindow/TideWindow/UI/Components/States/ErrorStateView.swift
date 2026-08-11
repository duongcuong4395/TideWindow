//
//  ErrorStateView.swift
//  TideWindow
//
//  Inline error surface with a retry. PRD §13.1.
//
//  Note on ordering: the Phase 3 task list places this component in TASK_3.4 but
//  `AppError` in TASK_3.5, so this cannot take an `AppError` yet without
//  inverting the dependency. It therefore takes plain copy, and TASK_3.5 adds a
//  convenience `init(error:retry:)` that maps an `AppError` onto it. The
//  component stays independent of the error taxonomy either way, which is
//  correct: §9.4 gives every error its own recovery *action*, and only the call
//  site knows what that action is.
//
//  §16.5: this app ships no `.alert` at all. Every error in §9.4 has an inline
//  recovery surface, because an alert interrupts a decision the user is midway
//  through making.
//

import SwiftUI

struct ErrorStateView: View {
    let symbol: String
    let headline: String
    let message: String?
    let retryTitle: String
    let retry: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(
        symbol: String = "exclamationmark.triangle",
        headline: String,
        message: String? = nil,
        retryTitle: String,
        retry: @escaping () -> Void
    ) {
        self.symbol = symbol
        self.headline = headline
        self.message = message
        self.retryTitle = retryTitle
        self.retry = retry
    }

    var body: some View {
        VStack(spacing: Spacing.m) {
            Image(systemName: symbol)
                .font(.system(size: 28, weight: AppFonts.symbolWeight))
                // colorWarning is sanctioned here: this is a data-trust state,
                // not a verdict (AP-01).
                .foregroundStyle(AppColors.warning)

            Text(headline)
                .font(AppFonts.headline)
                .foregroundStyle(AppColors.textPrimary)
                .multilineTextAlignment(.center)

            if let message {
                Text(message)
                    .font(AppFonts.footnote)
                    .foregroundStyle(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(nil)
            }

            Button(retryTitle, action: retry)
                .buttonStyle(SecondaryButtonStyle(reduceMotion: reduceMotion))
        }
        .padding(Spacing.l)
        .frame(maxWidth: .infinity)
        .surfaceTier(.raised)
        .accessibilityElement(children: .combine)
        .accessibilityHint(Text(retryTitle))
        .accessibilityAddTraits(.isButton)
    }
}

#Preview {
    ErrorStateView(
        headline: "Couldn't load parking and access points.",
        message: "OpenStreetMap didn't respond.",
        retryTitle: "Try Again",
        retry: {}
    )
    .padding()
    .background(AppColors.background)
}
