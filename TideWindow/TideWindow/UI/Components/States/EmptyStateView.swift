//
//  EmptyStateView.swift
//  TideWindow
//
//  PRD §14.6 specifies nine empty states by screen, each with an exact SF Symbol,
//  final headline copy and a CTA. This component renders any of them; the copy
//  itself lives at the call site so §14.6 stays the single source of truth.
//
//  The symbol is always explicitly named by the caller — never "an appropriate
//  icon" chosen at render time.
//

import SwiftUI

struct EmptyStateView: View {
    let symbol: String
    let headline: String
    let message: String?
    let ctaTitle: String?
    let ctaAction: (() -> Void)?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    init(
        symbol: String,
        headline: String,
        message: String? = nil,
        ctaTitle: String? = nil,
        ctaAction: (() -> Void)? = nil
    ) {
        self.symbol = symbol
        self.headline = headline
        self.message = message
        self.ctaTitle = ctaTitle
        self.ctaAction = ctaAction
    }

    var body: some View {
        VStack(spacing: Spacing.l) {
            Image(systemName: symbol)
                // DESIGN: PRD §14.6 specifies 44pt for every empty-state symbol
                // by name. A symbol is not text — it carries no reading content
                // — and scaling it with Dynamic Type would break the 44pt figure
                // the PRD fixes for all nine empty states. The headline, body
                // and CTA beneath it all scale normally.
                .font(.system(size: 44, weight: AppFonts.symbolWeight))
                .foregroundStyle(AppColors.primary)
                .frame(width: 112, height: 112)
                .background(alignment: .bottom) {
                    WaveShape(amplitude: 4, wavelength: 80)
                        .fill(AppColors.mid)
                        .frame(height: 44)
                }
                .background(AppColors.shallow)
                .clipShape(.circle)
                .accessibilityHidden(true)

            Text(headline)
                .font(AppFonts.headline)
                .foregroundStyle(AppColors.textPrimary)
                .multilineTextAlignment(.center)

            if let message {
                Text(message)
                    .font(AppFonts.body)
                    .foregroundStyle(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(nil)
            }

            if let ctaTitle, let ctaAction {
                Button(ctaTitle, action: ctaAction)
                    .buttonStyle(PrimaryButtonStyle(reduceMotion: reduceMotion))
                    .padding(.top, Spacing.s)
            }
        }
        .padding(Spacing.xxl)
        .frame(maxWidth: .infinity)
        .opacity(appeared ? 1 : 0)
        .scaleEffect(appeared ? 1 : 0.96)
        .onAppear {
            withAnimation(AppMotion.respecting(AppMotion.screenEnter, reduceMotion: reduceMotion)) {
                appeared = true
            }
        }
        // One element, so VoiceOver reads the state as a sentence rather than
        // three disconnected fragments.
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    EmptyStateView(
        symbol: "mappin.and.ellipse",
        headline: "No spots yet",
        message: "Add the water you actually fish. TideWindow scores it against your rules.",
        ctaTitle: "Add a Spot",
        ctaAction: {}
    )
    .background(AppColors.background)
}
