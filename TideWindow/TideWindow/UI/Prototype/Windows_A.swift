//
//  Windows_A.swift — PROTOTYPE, Phase 3.5 only.
//
//  A, in one sentence: **the list is an unbroken ledger, and the score is a
//  full-width rule under each entry — the page reads as one continuous
//  measurement, with nothing boxed.**
//
//  Structural position: no cards, no containers, no dividers except at day
//  boundaries. Depth strategy is Tier 0 ONLY — whitespace and weight do all the
//  grouping. The score bar spans the full content width, so bar LENGTH is
//  comparable between rows at a glance without any shared axis being drawn.
//  Chrome dissolves: the day boundary is a gap plus a footnote date, never a
//  filled header.
//

#if DEBUG
import SwiftUI

struct WindowsPrototypeA: View {
    private let windows = PrototypeWindow.fixtures

    var body: some View {
        PrototypeContainer {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    dayHeader("Thursday 6 August")

                    ForEach(Array(windows.enumerated()), id: \.element.id) { index, window in
                        row(window)
                        if index < windows.count - 1 {
                            Spacer().frame(height: Spacing.xl)
                        }
                    }
                }
                .padding(.horizontal, Spacing.l)
                .padding(.vertical, Spacing.xl)
            }
        }
    }

    private func dayHeader(_ text: String) -> some View {
        Text(text)
            .font(AppFonts.footnote)
            .foregroundStyle(AppColors.textSecondary)
            .padding(.bottom, Spacing.m)
    }

    private func row(_ window: PrototypeWindow) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.s) {
                if window.isArmed {
                    Image(systemName: "bolt.horizontal.fill")
                        .font(.footnote.weight(AppFonts.symbolWeight))
                        .foregroundStyle(AppColors.accent)
                }

                Text(window.spot)
                    .font(window.verdict == .go ? AppFonts.headline : AppFonts.subheadline)
                    .foregroundStyle(window.verdict == .skip
                                     ? AppColors.textSecondary : AppColors.textPrimary)
                    .lineLimit(1)

                Spacer(minLength: Spacing.s)

                Text("\(window.start)–\(window.end)")
                    .font(AppFonts.numeric(AppFonts.subheadline))
                    .foregroundStyle(AppColors.textSecondary)
            }

            // Full-width rule. Length IS the score, and because every rule
            // starts at the same x and spans the same track, two rows are
            // directly comparable without drawing an axis.
            scoreRule(window)

            Text(window.rationale)
                .font(AppFonts.body)
                .foregroundStyle(AppColors.textSecondary)
                .lineLimit(1)
        }
    }

    private func scoreRule(_ window: PrototypeWindow) -> some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Rectangle()
                    .fill(AppColors.border)
                    .frame(height: 2)
                Rectangle()
                    .fill(fill(for: window))
                    .frame(width: geo.size.width * (Double(window.score) / 100.0), height: 2)
            }
            .frame(height: 2, alignment: .center)
        }
        .frame(height: 2)
    }

    /// AP-01: never a traffic light. Accent marks actionability only; everything
    /// else is greyscale, and the SKIP row is carried by opacity plus weight
    /// plus position, never by hue.
    private func fill(for window: PrototypeWindow) -> Color {
        switch window.verdict {
        case .go:       return AppColors.accent
        case .marginal: return AppColors.textSecondary
        case .skip:     return AppColors.textSecondary.opacity(0.3)
        }
    }
}
#endif
