//
//  TideCurveCanvas.swift
//  TideWindow
//
//  THE SIGNATURE MOMENT. The tide as water: two flat depth zones under a
//  `colorPrimary` surface line, as a nautical chart prints them, with the accent
//  Window Band as the one warm thing in it. No gradient (AP-03).
//
//  ── Rejection R-4, fixed here ────────────────────────────────────────────
//  Both Phase 3.5 prototypes drew the band as a FULL-HEIGHT COLUMN spanning the
//  chart top to bottom. The vocabulary records the result: "it swamps the 1.5pt
//  stroke and stops reading as water level". It was a defect in the winning
//  composition, explicitly deferred to Phase 4 — this is Phase 4.
//
//  The band is now CLIPPED UNDER THE CURVE: it fills the region between the
//  curve and the baseline, bounded left and right by the window's own times. So
//  its top edge IS the water surface, and the shape carries the same
//  information as the stroke instead of covering it.
//
//  That also resolves the single-emphasis problem the vocabulary flagged on the
//  same render — "the band and the Arm CTA as two competing amber masses". A
//  column and a filled button are two rectangles of similar weight; water under
//  a curve is unmistakably the dominant element and the button reads as a
//  control.
//

import SwiftUI

struct TideCurveCanvas: View {
    let curve: [CurvePoint]
    let window: TideWindow
    let bracketing: [TideExtreme]

    /// §5.4: the extremes are shown with their PUBLISHED times, so the label
    /// must be in the station's zone rather than the device's — the same rule
    /// R-2.3.1 applies to every other time in the app.
    var timeZoneIdentifier: String?
    /// The instant the readouts beneath describe. The vertical rule marks it.
    let readoutAt: Date
    /// The readouts in words. This is what VoiceOver says after each step.
    let spokenReadout: String
    /// VoiceOver's scrub: one step later (+1) or earlier (-1).
    let onStep: (Int) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Canvas { context, size in
            guard curve.count > 1, let bounds = Bounds(curve: curve, size: size) else { return }

            drawWater(in: &context, bounds: bounds)
            drawBand(in: &context, bounds: bounds)
            drawCurve(in: &context, bounds: bounds)
            drawExtremes(in: &context, bounds: bounds)
            drawScrubRule(in: &context, bounds: bounds)
        }
        // The labels have a fixed height to fit in. Larger, they were cut in half;
        // the readouts beneath give the same numbers at full size.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        // DP-7: one element that can be moved through time and heard as a graph.
        // Its value is what the readouts beneath show, so a step reads out the
        // same numbers a drag would.
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: spokenTitle))
        .accessibilityValue(Text(verbatim: spokenReadout))
        .accessibilityAdjustableAction(adjust)
        .accessibilityChartDescriptor(chartDescriptor)
    }

    func adjust(_ direction: AccessibilityAdjustmentDirection) {
        switch direction {
        case .increment: onStep(1)
        case .decrement: onStep(-1)
        @unknown default: break
        }
    }

    var chartDescriptor: TideChartDescriptor {
        TideChartDescriptor(
            title: spokenTitle, curve: curve,
            bracketing: bracketing, timeZoneIdentifier: timeZoneIdentifier
        )
    }

    private var spokenTitle: String {
        String(
            format: String(localized: "tide_chart.a11y.format"),
            Self.time(window.startAt, zone: timeZoneIdentifier),
            Self.time(window.endAt, zone: timeZoneIdentifier)
        )
    }

    // MARK: - Geometry

    /// The curve's own extents, so the drawing never depends on a magic y-scale.
    private struct Bounds {
        let start: Date
        let end: Date
        let minHeight: Double
        let maxHeight: Double
        let size: CGSize

        init?(curve: [CurvePoint], size: CGSize) {
            guard let first = curve.first, let last = curve.last,
                  let low = curve.map(\.heightMeters).min(),
                  let high = curve.map(\.heightMeters).max(),
                  last.time > first.time
            else { return nil }

            self.start = first.time
            self.end = last.time
            // A flat span would divide by zero. Padding by half a metre keeps a
            // near-flat curve readable rather than collapsing it onto the axis.
            self.minHeight = low == high ? low - 0.5 : low
            self.maxHeight = low == high ? high + 0.5 : high
            self.size = size
        }

        func x(_ date: Date) -> CGFloat {
            let span = end.timeIntervalSince(start)
            guard span > 0 else { return 0 }
            return size.width * CGFloat(date.timeIntervalSince(start) / span)
        }

        /// Headroom above the curve for §5.4's extreme labels.
        ///
        /// Without it a high sits exactly at the canvas top and its label has
        /// nowhere to go: placed above it is clipped, placed below it crosses
        /// the curve's own descending flanks. Two captures showed each failure
        /// in turn. Reserving the space is the fix; nudging the label was not.
        static let labelHeadroom: CGFloat = 18

        func y(_ height: Double) -> CGFloat {
            let span = maxHeight - minHeight
            guard span > 0 else { return size.height / 2 }
            let plot = max(size.height - Self.labelHeadroom * 2, 1)
            // Inverted: a HIGH tide is high on screen.
            return Self.labelHeadroom + plot * CGFloat(1 - (height - minHeight) / span)
        }
    }

    // MARK: - The band

    /// R-4's fix. The path follows the curve across the window's span, then
    /// closes down to the baseline — so the filled region is the water beneath
    /// the surface, not a rectangle laid over it.
    private func drawBand(in context: inout GraphicsContext, bounds: Bounds) {
        let inWindow = curve.filter { $0.time >= window.startAt && $0.time <= window.endAt }
        guard inWindow.count > 1 else { return }
        context.fill(
            water(under: inWindow, bounds: bounds),
            with: .color(AppColors.accentFill.opacity(AppTheme.bandFillOpacity))
        )
    }

    /// The region between a stretch of the curve and the baseline.
    private func water(under points: [CurvePoint], bounds: Bounds) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: bounds.x(points[0].time), y: bounds.size.height))
        for point in points {
            path.addLine(to: CGPoint(x: bounds.x(point.time), y: bounds.y(point.heightMeters)))
        }
        path.addLine(
            to: CGPoint(x: bounds.x(points[points.count - 1].time), y: bounds.size.height)
        )
        path.closeSubpath()
        return path
    }

    // MARK: - The water

    private func drawWater(in context: inout GraphicsContext, bounds: Bounds) {
        let body = water(under: curve, bounds: bounds)
        context.fill(body, with: .color(AppColors.shallow))

        let middle = bounds.y((bounds.minHeight + bounds.maxHeight) / 2)
        var deeper = context
        deeper.clip(to: body)
        deeper.fill(
            Path(CGRect(x: 0, y: middle, width: bounds.size.width, height: bounds.size.height)),
            with: .color(AppColors.mid)
        )
    }

    // MARK: - The curve

    private func drawCurve(in context: inout GraphicsContext, bounds: Bounds) {
        var path = Path()
        path.move(to: CGPoint(x: bounds.x(curve[0].time), y: bounds.y(curve[0].heightMeters)))
        for point in curve.dropFirst() {
            path.addLine(to: CGPoint(x: bounds.x(point.time), y: bounds.y(point.heightMeters)))
        }
        context.stroke(
            path,
            with: .color(AppColors.primary),
            style: StrokeStyle(lineWidth: AppTheme.curveStroke, lineCap: .round, lineJoin: .round)
        )
    }

    /// §5.4's teaching moment: the two published extremes are marked ON the
    /// curve AND LABELLED with their published time and height, "so the user
    /// can see the derivation rather than being asked to trust it".
    ///
    /// They were bare dots until TASK_6.3. A dot marks a place; it teaches
    /// nothing. The labels are also what make the chart readable under RTL,
    /// where the axis deliberately does NOT mirror (see the Decision Log): with
    /// times on the curve, an RTL reader can see which way time runs instead of
    /// inferring it from a direction the chart no longer implies.
    private func drawExtremes(in context: inout GraphicsContext, bounds: Bounds) {
        for extreme in bracketing {
            let point = CGPoint(x: bounds.x(extreme.timestamp), y: bounds.y(extreme.heightMeters))
            let dot = Path(
                ellipseIn: CGRect(
                    x: point.x - AppTheme.extremeMarkerRadius,
                    y: point.y - AppTheme.extremeMarkerRadius,
                    width: AppTheme.extremeMarkerRadius * 2,
                    height: AppTheme.extremeMarkerRadius * 2
                )
            )
            context.fill(dot, with: .color(AppColors.primary))

            let label = context.resolve(
                Text(verbatim: Self.extremeLabel(extreme, zone: timeZoneIdentifier))
                    .font(AppFonts.numeric(AppFonts.caption2))
                    .foregroundStyle(AppColors.textPrimary)
            )
            let size = label.measure(in: bounds.size)

            // Kept inside the canvas: an extreme near either edge would
            // otherwise draw its label off-screen, which is where a label is
            // least useful and most obviously broken.
            let x = min(max(point.x - size.width / 2, 3), bounds.size.width - size.width - 3)
            // Above a high, below a low — unconditionally, because
            // `Bounds.labelHeadroom` now reserves the room for it.
            //
            // Three captures to get here. Clamping alone drew the peak's label
            // ON the curve stroke; auto-flipping to "below" put it across the
            // curve's descending flanks. Reserving space in the PLOT is the
            // fix — once the space exists the conditional has nothing to do,
            // and a conditional that never varies is just a place for the next
            // reader to look for a rule that is not there.
            let y = extreme.kind == .high
                ? point.y - size.height - Spacing.xs
                : point.y + Spacing.xs

            // On a plate of its own: a low at the edge of the band had half its
            // label on water and half on amber, and no ink is readable on both.
            let plate = CGRect(origin: CGPoint(x: x, y: y), size: size).insetBy(dx: -3, dy: -1)
            context.fill(
                Path(roundedRect: plate, cornerRadius: Spacing.xs), with: .color(AppColors.surface)
            )
            context.draw(label, at: CGPoint(x: x, y: y), anchor: .topLeading)
        }
    }

    /// "09:42 · 1.8 m" — the published time and height, which is what §5.4
    /// means by showing the derivation.
    static func extremeLabel(_ extreme: TideExtreme, zone: String?) -> String {
        "\(time(extreme.timestamp, zone: zone)) · \(String(format: "%.1f", extreme.heightMeters)) m"
    }

    static func time(
        _ date: Date, zone: String?, style: Date.FormatStyle = .dateTime.hour().minute(),
        device: TimeZone = .autoupdatingCurrent
    ) -> String {
        guard let zone, let timeZone = TimeZone(identifier: zone) else { return date.formatted(style) }
        var style = style
        style.timeZone = timeZone
        return timeZone.naming(date.formatted(style), at: date, device: device)
    }

    /// The time being read. A hairline, not a handle: §12 says direct
    /// manipulation, and a draggable-looking knob on a chart that responds to
    /// touch anywhere would suggest the knob is the only place that works.
    private func drawScrubRule(in context: inout GraphicsContext, bounds: Bounds) {
        guard readoutAt >= bounds.start, readoutAt <= bounds.end else { return }

        let x = bounds.x(readoutAt)
        var rule = Path()
        rule.move(to: CGPoint(x: x, y: 0))
        rule.addLine(to: CGPoint(x: x, y: bounds.size.height))
        context.stroke(
            rule,
            with: .color(AppColors.textPrimary.opacity(AppTheme.scrubRuleOpacity)),
            style: StrokeStyle(lineWidth: AppTheme.hairline)
        )
    }
}
