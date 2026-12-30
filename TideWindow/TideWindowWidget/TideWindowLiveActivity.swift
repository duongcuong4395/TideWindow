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
                DynamicIslandExpandedRegion(.leading, priority: 1) {
                    Label {
                        Text(context.attributes.spotName)
                            .font(.caption)
                            .lineLimit(1)
                    } icon: {
                        Image(systemName: "water.waves")
                    }
                    .foregroundStyle(ActivityPalette.accent)
                    .padding(.leading, 8)
                    .dynamicIsland(verticalPlacement: .belowIfTooWide)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 6) {
                        Countdowns(context: context)
                        WindowBand(context: context)
                        ConditionsLine(context: context)
                    }
                    // Clear of the rounded corners.
                    .padding(.horizontal, 8)
                    .padding(.bottom, 4)
                }
            } compactLeading: {
                Image(systemName: "water.waves")
                    .foregroundStyle(ActivityPalette.accent)
            } compactTrailing: {
                NextCountdown(context: context)
                    .font(.caption2.monospacedDigit())
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    // AP-07: the compact trailing region is a few points wide and
                    // ticks every second. Without monospaced digits the whole
                    // Dynamic Island resizes on every tick.
                    .frame(maxWidth: 50)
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
            Text(context.attributes.spotName)
                .font(.headline)
                .lineLimit(1)
            Countdowns(context: context)
            WindowBand(context: context)
            ConditionsLine(context: context)
        }
        .padding(16)
        .activityBackgroundTint(nil)
        .activitySystemActionForegroundColor(ActivityPalette.accent)
    }
}

// MARK: - Countdowns

// Nothing here is redrawn while the app is closed, not even a `TimelineView`.
// The system ticks only `Text` and `ProgressView` made from a time interval, so
// both must read correctly at any moment until the app is next opened.
//
// The one exception is the stale date, which the app sets to the opening. The
// system then switches to a second drawing, made in advance with `isStale` true.

/// To the opening, then to the end.
private struct NextCountdown: View {
    let context: ActivityViewContext<TideWindowActivityAttributes>

    var body: some View {
        // `.now` is when this was drawn, not when it is seen.
        let isOpen = context.isStale || context.attributes.windowStart <= .now
        Text(
            timerInterval: .distantPast...(isOpen ? context.attributes.windowEnd : context.attributes.windowStart),
            countsDown: true
        )
    }
}

/// Both, because the label of a single one could not change at the opening.
private struct Countdowns: View {
    let context: ActivityViewContext<TideWindowActivityAttributes>

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            countdown("activity.opens_in", to: context.attributes.windowStart)
            countdown("activity.closes_in", to: context.attributes.windowEnd)
        }
        .font(.subheadline.monospacedDigit())
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }

    private func countdown(_ label: String.LocalizationValue, to date: Date) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(String(localized: label, bundle: .main))
                .foregroundStyle(.secondary)
            Text(timerInterval: .distantPast...date, countsDown: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - The band

/// §12: the signature moment, following the user out of the app. A
/// `ProgressView`, because the system fills it by itself.
private struct WindowBand: View {
    let context: ActivityViewContext<TideWindowActivityAttributes>

    var body: some View {
        ProgressView(
            timerInterval: context.attributes.windowStart...context.attributes.windowEnd,
            countsDown: false, label: { EmptyView() }, currentValueLabel: { EmptyView() }
        )
        .progressViewStyle(.linear)
        .tint(ActivityPalette.accent)
        .accessibilityHidden(true)
    }
}

// MARK: - Conditions

private struct ConditionsLine: View {
    let context: ActivityViewContext<TideWindowActivityAttributes>

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 6) {
                if let height {
                    Text(height)
                    Text(verbatim: "·")
                }
                Text(wind)
            }
            // AC2: the forecast carries its fetch time, so the user can judge
            // the number however long ago it was put here.
            if let wind = context.state.wind {
                Text(
                    String(
                        format: String(localized: "activity.forecast.format", bundle: .main),
                        wind.fetchedAt.formatted(.dateTime.day().month(.abbreviated).hour().minute())
                    )
                )
                .foregroundStyle(wind.isStale ? ActivityPalette.warning : .secondary)
            }
        }
        .font(.footnote.monospacedDigit())
        .foregroundStyle(.secondary)
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .accessibilityElement(children: .combine)
    }

    /// AP-05 / R-1.2.2: value, unit and datum as ONE string, or not at all.
    private var height: String? {
        guard let open = context.state.heightAtOpenMeters,
              let close = context.state.heightAtCloseMeters,
              context.attributes.datum.isEmpty == false
        else { return nil }
        return String(
            format: String(localized: "activity.height.format", bundle: .main),
            open, close, context.attributes.datum
        )
    }

    /// AC12: the bearing is TEXT, never an arrow. An unmirrored arrow glyph
    /// under RTL points at the opposite compass bearing.
    private var wind: String {
        guard let wind = context.state.wind else {
            return String(localized: "activity.wind.none", bundle: .main)
        }
        let format = wind.isGust
            ? String(localized: "activity.gust.format", bundle: .main)
            : String(localized: "activity.wind.format", bundle: .main)
        return String(format: format, wind.knots, wind.fromCompass)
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
