//
//  TideCurveCanvas.swift
//  TideWindow
//
//  THE SIGNATURE MOMENT. §12: 1.5pt `colorPrimary` stroke, no gradient fill
//  (AP-03), with the accent Window Band.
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
    /// nil = "now". The vertical rule tracks it.
    let scrubbedAt: Date?
    let now: Date

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Canvas { context, size in
            guard curve.count > 1, let bounds = Bounds(curve: curve, size: size) else { return }

            drawBand(in: &context, bounds: bounds)
            drawCurve(in: &context, bounds: bounds)
            drawExtremes(in: &context, bounds: bounds)
            drawScrubRule(in: &context, bounds: bounds)
        }
        // Decorative as a whole: the readouts beneath carry every number, with
        // units and datum, in text VoiceOver can read. A Canvas cannot be
        // navigated, so duplicating it as one long label would be worse.
        .accessibilityHidden(true)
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

        func y(_ height: Double) -> CGFloat {
            let span = maxHeight - minHeight
            guard span > 0 else { return size.height / 2 }
            // Inverted: a HIGH tide is high on screen.
            return size.height * CGFloat(1 - (height - minHeight) / span)
        }
    }

    // MARK: - The band

    /// R-4's fix. The path follows the curve across the window's span, then
    /// closes down to the baseline — so the filled region is the water beneath
    /// the surface, not a rectangle laid over it.
    private func drawBand(in context: inout GraphicsContext, bounds: Bounds) {
        let inWindow = curve.filter { $0.time >= window.startAt && $0.time <= window.endAt }
        guard inWindow.count > 1 else { return }

        var path = Path()
        path.move(to: CGPoint(x: bounds.x(inWindow[0].time), y: bounds.size.height))
        for point in inWindow {
            path.addLine(to: CGPoint(x: bounds.x(point.time), y: bounds.y(point.heightMeters)))
        }
        path.addLine(
            to: CGPoint(x: bounds.x(inWindow[inWindow.count - 1].time), y: bounds.size.height)
        )
        path.closeSubpath()

        context.fill(path, with: .color(AppColors.accent.opacity(AppTheme.bandFillOpacity)))
    }

    // MARK: - The curve

    /// AP-03 forbids a gradient fill under the whole curve — the thing that
    /// makes every weather app look alike. The stroke carries it, and the ONLY
    /// filled region on this chart is the window itself, which is the point.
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
    /// curve, so the user can see that the window was derived from them.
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
        }
    }

    /// The scrub position, or now. A hairline, not a handle: §12 says direct
    /// manipulation, and a draggable-looking knob on a chart that responds to
    /// touch anywhere would suggest the knob is the only place that works.
    private func drawScrubRule(in context: inout GraphicsContext, bounds: Bounds) {
        let at = scrubbedAt ?? now
        guard at >= bounds.start, at <= bounds.end else { return }

        let x = bounds.x(at)
        var rule = Path()
        rule.move(to: CGPoint(x: x, y: 0))
        rule.addLine(to: CGPoint(x: x, y: bounds.size.height))
        context.stroke(
            rule,
            with: .color(AppColors.textSecondary.opacity(AppTheme.scrubRuleOpacity)),
            style: StrokeStyle(lineWidth: AppTheme.hairline)
        )
    }
}
