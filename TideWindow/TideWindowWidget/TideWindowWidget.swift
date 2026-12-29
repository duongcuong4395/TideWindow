//
//  TideWindowWidget.swift
//  TideWindowWidget
//
//  E03-F02 — Home & Lock Screen widget. AC1–AC6.
//
//  §5.1's Window Chaser checks conditions "several times a day, often without
//  a decision to make". This surface is that check at zero taps, so its job is
//  to be READ, not explored: no interaction beyond one deep link per row.
//

import SwiftUI
import WidgetKit

struct WindowTimelineProvider: TimelineProvider {

    let source: any WidgetWindowSource

    init(source: any WidgetWindowSource = SharedStoreWindowSource()) {
        self.source = source
    }

    func placeholder(in context: Context) -> WindowEntry {
        WindowEntry(date: .now, windows: [], hasSpots: true)
    }

    func getSnapshot(in context: Context, completion: @escaping (WindowEntry) -> Void) {
        completion(entries(from: .now).first ?? placeholder(in: context))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WindowEntry>) -> Void) {
        let now = Date.now
        let built = entries(from: now)
        // `.after` the last entry, not `.atEnd`: `.atEnd` asks for a refresh
        // when the timeline runs out, which for a 48-hour timeline is two days
        // of the same three windows if the app never runs. Predictions are
        // computed far ahead, but the SCORES are not — a re-read tomorrow picks
        // up whatever the app has rescored since.
        let refresh = now.addingTimeInterval(WindowTimeline.horizon / 2)
        completion(Timeline(entries: built, policy: .after(refresh)))
    }

    private func entries(from date: Date) -> [WindowEntry] {
        do {
            let loaded = try source.load()
            return WindowTimeline.entries(
                from: loaded.windows, start: date, hasSpots: loaded.hasSpots
            )
        } catch {
            // AC2's distinction, held under failure: `hasSpots: true` means the
            // widget says "no windows right now" rather than "add a spot". A
            // store we cannot open tells us nothing about whether the user has
            // spots, and guessing wrong sends them to add a spot they have.
            return [WindowEntry(date: date, windows: [], hasSpots: true)]
        }
    }
}

struct TideWindowWidget: Widget {
    let kind = "TideWindowNextWindow"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: WindowTimelineProvider()) { entry in
            WindowWidgetView(entry: entry)
                // Dark in both appearances, so the text on it is light in both.
                .environment(\.colorScheme, .dark)
                .containerBackground(WidgetPalette.deep, for: .widget)
        }
        .configurationDisplayName(Text("widget.display_name", bundle: .main))
        .description(Text("widget.description", bundle: .main))
        // AC3 names small and medium. Large is deliberately absent: it would
        // hold six rows, and a list of six is the Windows tab — a widget that
        // duplicates a screen gives the user a reason to stop opening the app
        // that the app has no way to serve well.
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
