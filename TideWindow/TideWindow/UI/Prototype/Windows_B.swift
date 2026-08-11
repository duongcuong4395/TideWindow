//
//  Windows_B.swift — PROTOTYPE, Phase 3.5 only.
//
//  B, in one sentence: **each window is a discrete instrument card, and the
//  score is a vertical gauge at its leading edge — the page reads as a stack of
//  separate readings you compare one against the next.**
//
//  Structural position: Tier 1 cards do the grouping, so whitespace does not
//  have to. Score is a leading VERTICAL gauge, which puts magnitude at the same
//  x for every card and makes the eye scan a single column rather than five
//  separate rules. Chrome is present: the day boundary is a real labelled
//  divider, not an absence.
//
//  This is the honest alternative to A, not a restyle of it: different depth
//  strategy (elevation vs whitespace), different score geometry (vertical gauge
//  vs horizontal rule), different grouping (container vs rhythm).
//

#if DEBUG
import SwiftUI

struct WindowsPrototypeB: View {
    private let windows = PrototypeWindow.fixtures

    var body: some View {
        PrototypeContainer {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: Spacing.m) {
                    dayDivider("Thursday 6 August")

                    ForEach(windows) { window in
                        card(window)
                    }
                }
                .padding(.horizontal, Spacing.l)
                .padding(.vertical, Spacing.l)
            }
        }
    }

    private func dayDivider(_ text: String) -> some View {
        HStack(spacing: Spacing.s) {
            Text(text)
                .font(AppFonts.footnote)
                .foregroundStyle(AppColors.textSecondary)
            Rectangle()
                .fill(AppColors.border)
                .frame(height: 1)
        }
        .padding(.top, Spacing.s)
    }

    private func card(_ window: PrototypeWindow) -> some View {
        HStack(alignment: .top, spacing: Spacing.m) {
            gauge(window)

            VStack(alignment: .leading, spacing: Spacing.xs) {
                HStack(alignment: .firstTextBaseline, spacing: Spacing.xs) {
                    Text(window.spot)
                        .font(window.verdict == .go ? AppFonts.headline : AppFonts.subheadline)
                        .foregroundStyle(window.verdict == .skip
                                         ? AppColors.textSecondary : AppColors.textPrimary)
                        .lineLimit(1)

                    if window.isArmed {
                        Image(systemName: "bolt.horizontal.fill")
                            .font(.footnote.weight(AppFonts.symbolWeight))
                            .foregroundStyle(AppColors.accent)
                    }
                }

                Text("\(window.start)–\(window.end)")
                    .font(AppFonts.numeric(AppFonts.footnote))
                    .foregroundStyle(AppColors.textSecondary)

                Text(window.rationale)
                    .font(AppFonts.body)
                    .foregroundStyle(AppColors.textSecondary)
                    .lineLimit(2)
            }

            Spacer(minLength: 0)

            Text("\(window.score)")
                .font(AppFonts.numericTitle2)
                .foregroundStyle(window.verdict == .go
                                 ? AppColors.textPrimary : AppColors.textSecondary)
        }
        .padding(Spacing.l)
        .frame(minHeight: AppTheme.rowHeight, alignment: .top)
        // Tier 1: fill + hairline, never a shadow. Enforced by the modifier so
        // AP-02 cannot be violated even by accident.
        .surfaceTier(.raised)
    }

    /// Vertical gauge — magnitude at a fixed x across every card.
    private func gauge(_ window: PrototypeWindow) -> some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                Capsule()
                    .fill(AppColors.border)
                    .frame(width: 4)
                Capsule()
                    .fill(fill(for: window))
                    .frame(width: 4, height: geo.size.height * (Double(window.score) / 100.0))
            }
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .frame(width: 4, height: 52)
    }

    private func fill(for window: PrototypeWindow) -> Color {
        switch window.verdict {
        case .go:       return AppColors.accent
        case .marginal: return AppColors.textSecondary
        case .skip:     return AppColors.textSecondary.opacity(0.3)
        }
    }
}
#endif
