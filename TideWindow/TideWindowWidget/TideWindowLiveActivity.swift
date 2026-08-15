//
//  TideWindowLiveActivity.swift
//  TideWindowWidget
//
//  E03-F01 §12: the Lock Screen presentation and all three Dynamic Island
//  presentations.
//
//  HIG-03 governs everything here: these presentations support no interactive
//  controls, so nothing may RESEMBLE a button. There is no Button, no
//  bordered background behind a label, no chevron — a control the user can see
//  and cannot press is worse than no control.
//
//  A separate process from the app, so this file may not reference AppTheme,
//  AppColors or any Domain type. The tokens it needs are restated below and
//  marked as such; that duplication is the cost of the process boundary, not an
//  oversight.
//

import ActivityKit
import SwiftUI
import WidgetKit

struct TideWindowLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TideWindowActivityAttributes.self) { context in
            LockScreenView(context: context)
                // §17.3 / HIG-03: the whole presentation is the tap target, and
                // it lands on CONTENT.
                .widgetURL(URL(string: "tidewindow://window/\(context.attributes.windowId.uuidString)"))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label {
                        Text(context.attributes.spotName)
                            .font(.caption)
                            .lineLimit(1)
                    } icon: {
                        Image(systemName: "water.waves")
                    }
                    .foregroundStyle(ActivityPalette.accent)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(
                        timerInterval: context.attributes.windowStart...context.attributes.windowEnd,
                        countsDown: true
                    )
                    .font(.caption.monospacedDigit())
                    .multilineTextAlignment(.trailing)
                    .foregroundStyle(.secondary)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 6) {
                        WindowBand(context: context)
                        ConditionsLine(context: context)
                    }
                }
            } compactLeading: {
                Image(systemName: "water.waves")
                    .foregroundStyle(ActivityPalette.accent)
            } compactTrailing: {
                Text(
                    timerInterval: context.attributes.windowStart...context.attributes.windowEnd,
                    countsDown: true
                )
                .font(.caption2.monospacedDigit())
                // AP-07: the compact trailing region is a few points wide and
                // ticks every second. Without monospaced digits the whole
                // Dynamic Island resizes on every tick.
                .frame(maxWidth: 44)
            } minimal: {
                Image(systemName: "water.waves")
                    .foregroundStyle(ActivityPalette.accent)
            }
            .widgetURL(URL(string: "tidewindow://window/\(context.attributes.windowId.uuidString)"))
        }
    }
}

// MARK: - Lock Screen

private struct LockScreenView: View {
    let context: ActivityViewContext<TideWindowActivityAttributes>

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(context.attributes.spotName)
                    .font(.headline)
                    .lineLimit(1)
                Spacer(minLength: 8)
                Text(
                    timerInterval: context.attributes.windowStart...context.attributes.windowEnd,
                    countsDown: true
                )
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(maxWidth: 80, alignment: .trailing)
            }

            WindowBand(context: context)
            ConditionsLine(context: context)
        }
        .padding(16)
        .activityBackgroundTint(nil)
        .activitySystemActionForegroundColor(ActivityPalette.accent)
    }
}

// MARK: - The band

/// §12: 6pt tall, and the ONE place `AppMotion.windowBandFill` appears outside
/// Spot Detail. It is the signature moment following the user out of the app.
///
/// Driven by `TimelineView(.periodic)` rather than an animation: the extension
/// is not running continuously, so an `withAnimation` here would freeze the
/// moment the process is suspended. AC7's reduce-motion fallback — "discrete
/// one-minute steps" — is therefore the DEFAULT behaviour, and the one-second
/// cadence is the enhancement.
private struct WindowBand: View {
    let context: ActivityViewContext<TideWindowActivityAttributes>

    var body: some View {
        TimelineView(.periodic(from: context.attributes.windowStart, by: 1)) { timeline in
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(.quaternary)
                    Capsule()
                        .fill(ActivityPalette.accent)
                        .frame(width: proxy.size.width * fraction(at: timeline.date))
                }
            }
            .frame(height: 6)      // §12 UI Spec: Window Band 6pt tall
        }
        .accessibilityHidden(true)
    }

    /// Clamped at both ends: before the window opens the band is empty rather
    /// than negative, and after it closes it is full rather than overflowing.
    private func fraction(at date: Date) -> Double {
        let total = context.attributes.windowEnd
            .timeIntervalSince(context.attributes.windowStart)
        guard total > 0 else { return 0 }
        let elapsed = date.timeIntervalSince(context.attributes.windowStart)
        return min(1, max(0, elapsed / total))
    }
}

// MARK: - Conditions

private struct ConditionsLine: View {
    let context: ActivityViewContext<TideWindowActivityAttributes>

    var body: some View {
        HStack(spacing: 6) {
            // AP-05 / R-1.2.2: a height never appears without its datum, and
            // that rule does not stop at the app's edge.
            // AP-05: height + unit + datum as ONE string, never a bare
            // numeral. The Lock Screen is where a naked score would be least
            // checkable — the rejected reference app's exact failure.
            Text(
                String(
                    format: String(localized: "activity.height.format", bundle: .main),
                    context.state.tideHeightMeters, context.attributes.datum
                )
            )
            Text(verbatim: "·")
            // AC12: the bearing is TEXT, never an arrow. An unmirrored arrow
            // glyph under RTL points at the opposite compass bearing.
            Text(
                String(
                    format: String(localized: "activity.gust.format", bundle: .main),
                    context.state.gustKnots, context.state.windFromCompass
                )
            )

            if context.state.isStale {
                Text(verbatim: "·")
                // AC2: the stale marker carries the FETCH TIME, so the user can
                // judge the number rather than only being told to distrust it.
                Text(context.state.fetchedAt, style: .time)
                    .foregroundStyle(ActivityPalette.warning)
            }
        }
        .font(.footnote.monospacedDigit())
        .foregroundStyle(.secondary)
        .lineLimit(1)
    }
}

// MARK: - Palette

/// The extension is a separate binary and cannot see `AppColors`. These are the
/// same two asset names, resolved from the EXTENSION's own asset catalog —
/// which is why the colours are referenced by name rather than restated as hex:
/// a literal here would drift from PRD §0.3 the first time the palette moves.
private enum ActivityPalette {
    static let accent = Color("colorAccent")
    static let warning = Color("colorWarning")
}
