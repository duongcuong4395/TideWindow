//
//  SpotDetail_B.swift — PROTOTYPE, Phase 3.5 only.
//
//  B, in one sentence: **the verdict is the hero — a single large number states
//  the answer, and the curve is a quiet evidence strip beneath it that you
//  consult only if you doubt the number.**
//
//  Structural position: the chart is demoted to proof. This tests the thesis
//  claim directly — design-direction.md says "the home screen is a ranked
//  verdict list, not a tide chart. The chart is the proof, one tap down." B asks
//  whether that logic should continue to hold ON the detail screen, or whether
//  the detail screen is precisely where the chart stops being subordinate.
//
//  If A wins, the curve is the point once you commit to a spot.
//  If B wins, the verdict dominates everywhere and the chart never leads.
//  Both are defensible from the direction, which is what makes this a real
//  alternative rather than a restyle.
//

#if DEBUG
import SwiftUI

struct SpotDetailPrototypeB: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        PrototypeContainer {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.xl) {
                    verdictBlock
                    evidenceStrip
                    factorRows
                }
                .padding(.horizontal, Spacing.l)
                .padding(.vertical, Spacing.l)
            }
            .safeAreaInset(edge: .bottom) {
                Button("Arm Window") {}
                    .buttonStyle(PrimaryButtonStyle(reduceMotion: reduceMotion))
                    .padding(.horizontal, Spacing.l)
                    .padding(.bottom, Spacing.s)
            }
        }
    }

    /// The answer, stated. Score is the dominant element on the screen; the word
    /// GO is deliberately smaller than the number, because the number carries
    /// how far from GO it is and the word does not.
    private var verdictBlock: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            Text("Cove B")
                .font(AppFonts.title2)
                .tracking(AppFonts.title2Tracking)
                .foregroundStyle(AppColors.textPrimary)

            HStack(alignment: .firstTextBaseline, spacing: Spacing.s) {
                Text("82")
                    .font(.system(.largeTitle, design: .default).weight(.semibold).monospacedDigit())
                    .foregroundStyle(AppColors.textPrimary)

                Text("GO")
                    .font(AppFonts.headline)
                    .foregroundStyle(AppColors.accent)

                Spacer(minLength: 0)

                Text("4:10 PM–6:40 PM")
                    .font(AppFonts.numeric(AppFonts.subheadline))
                    .foregroundStyle(AppColors.textSecondary)
            }

            Text("Falling tide, gust 9 kt from NW")
                .font(AppFonts.body)
                .foregroundStyle(AppColors.textSecondary)

            Text("Point Bonita · 9414815 · MLLW · observed 4:02 PM")
                .font(AppFonts.caption)
                .foregroundStyle(AppColors.textSecondary)
        }
    }

    /// Evidence, not hero: ~120pt, no axis labels, no readout row of its own.
    private var evidenceStrip: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            TideCurvePrototype(bandFill: 0.42, height: 120)
            Text("Tap to scrub")
                .font(AppFonts.caption)
                .foregroundStyle(AppColors.textSecondary)
        }
    }

    private var factorRows: some View {
        VStack(spacing: 0) {
            factorRow("Tide", contribution: "50 of 50", fraction: 1.0)
            Divider().overlay(AppColors.border)
            factorRow("Wind", contribution: "22 of 30", fraction: 0.73)
            Divider().overlay(AppColors.border)
            factorRow("Conditions", contribution: "10 of 20", fraction: 0.5)
        }
        .padding(.horizontal, Spacing.l)
        .padding(.vertical, Spacing.s)
        .surfaceTier(.raised)
    }

    private func factorRow(_ name: String, contribution: String, fraction: Double) -> some View {
        HStack(spacing: Spacing.m) {
            Text(name)
                .font(AppFonts.subheadline)
                .foregroundStyle(AppColors.textPrimary)
                .frame(width: 92, alignment: .leading)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(AppColors.border).frame(height: 4)
                    Capsule().fill(AppColors.textSecondary)
                        .frame(width: geo.size.width * fraction, height: 4)
                }
                .frame(maxHeight: .infinity, alignment: .center)
            }
            .frame(height: 16)

            Text(contribution)
                .font(AppFonts.numeric(AppFonts.footnote))
                .foregroundStyle(AppColors.textSecondary)
        }
        .frame(minHeight: 40)
    }
}
#endif
