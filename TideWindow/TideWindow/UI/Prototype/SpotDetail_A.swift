//
//  SpotDetail_A.swift — PROTOTYPE, Phase 3.5 only.
//
//  A, in one sentence: **the tide curve is the hero — it owns the top 40% of the
//  screen, the Window Band burns inside it, and every number is subordinate
//  commentary underneath.**
//
//  Structural position: the chart dominates. This is the screen where the curve
//  finally earns the space the ranked list denied it, and the band is the
//  brightest thing on the display by a wide margin. Readouts sit BELOW as a
//  compact instrument strip; the Arm button is pinned to the safe area so it
//  never competes with the chart for attention.
//

#if DEBUG
import SwiftUI

struct SpotDetailPrototypeA: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        PrototypeContainer {
            VStack(alignment: .leading, spacing: 0) {
                header

                TideCurvePrototype(bandFill: 0.42, height: 260)
                    .padding(.top, Spacing.l)

                readouts
                    .padding(.top, Spacing.xl)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, Spacing.l)
            .padding(.top, Spacing.l)
            .safeAreaInset(edge: .bottom) {
                Button("Arm Window") {}
                    .buttonStyle(PrimaryButtonStyle(reduceMotion: reduceMotion))
                    .padding(.horizontal, Spacing.l)
                    .padding(.bottom, Spacing.s)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text("Cove B")
                .font(AppFonts.title2)
                .tracking(AppFonts.title2Tracking)
                .foregroundStyle(AppColors.textPrimary)

            // Provenance sits with the title, not hidden in a footer: the whole
            // premium claim is that these are the real NOAA numbers.
            Text("Point Bonita · 9414815 · 4.1 km")
                .font(AppFonts.footnote)
                .foregroundStyle(AppColors.textSecondary)
        }
    }

    private var readouts: some View {
        HStack(alignment: .top, spacing: Spacing.xl) {
            readout("1.2", unit: "m MLLW", caption: "at 4:10 PM")
            readout("9", unit: "kt NW", caption: "gust 11")
            readout("82", unit: "score", caption: "GO")
        }
    }

    private func readout(_ value: String, unit: String, caption: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.xs) {
                Text(value)
                    .font(AppFonts.numericTitle2)
                    .foregroundStyle(AppColors.textPrimary)
                Text(unit)
                    .font(AppFonts.footnote)
                    .foregroundStyle(AppColors.textSecondary)
            }
            // AP-05: the observation time travels with the number.
            Text(caption)
                .font(AppFonts.caption)
                .foregroundStyle(AppColors.textSecondary)
        }
    }
}

/// The signature moment, rendered. A single 1.5pt stroke with NO gradient fill
/// (AP-03), so the accent band is the only lit region on the chart.
struct TideCurvePrototype: View {
    let bandFill: Double
    let height: CGFloat

    var body: some View {
        Canvas { context, size in
            let curve = Path { path in
                path.move(to: CGPoint(x: 0, y: size.height * 0.72))
                path.addCurve(
                    to: CGPoint(x: size.width, y: size.height * 0.60),
                    control1: CGPoint(x: size.width * 0.30, y: size.height * 1.05),
                    control2: CGPoint(x: size.width * 0.66, y: size.height * 0.02)
                )
            }

            // The Window Band: the qualifying span, filled left-to-right in real
            // time. The ONLY filled region on the chart.
            let bandStart = size.width * 0.34
            let bandWidth = size.width * 0.38
            let band = CGRect(x: bandStart, y: 0, width: bandWidth, height: size.height)
            context.fill(Path(band), with: .color(AppColors.accent.opacity(0.16)))

            let lit = CGRect(x: bandStart, y: 0, width: bandWidth * bandFill, height: size.height)
            context.fill(Path(lit), with: .color(AppColors.accent.opacity(0.34)))

            context.stroke(curve, with: .color(AppColors.primary), lineWidth: AppTheme.curveStroke)

            // "now" marker — where the band has filled to.
            let nowX = bandStart + bandWidth * bandFill
            var marker = Path()
            marker.move(to: CGPoint(x: nowX, y: 0))
            marker.addLine(to: CGPoint(x: nowX, y: size.height))
            context.stroke(marker, with: .color(AppColors.accent), lineWidth: 1.5)
        }
        .frame(height: height)
        .accessibilityLabel("Tide curve, 4:10 PM to 6:40 PM window")
    }
}
#endif
