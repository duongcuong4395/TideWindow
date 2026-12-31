//
//  WindowTimeline.swift
//  TideWindow
//
//  E03-F02 AC1 · AC3 · AC5. R-2.3.1 (ordering) · R-2.5.2 (staleness).
//
//  The entry generation is a PURE function of (windows, start instant). No
//  SwiftData, no store, no clock — so AC1's "every 30 minutes out to 48 hours,
//  zero network calls" is a property a test can assert rather than a claim
//  about a provider that can only be exercised by the system.
//
//  Lives in the APP target and is compiled into the extension, like
//  `TideWindowActivityAttributes`. The test bundle links the app, not the
//  extension, so logic that lives only in the extension cannot be tested at
//  all — and the ranking rules this applies (R-2.3.1) are app rules the widget
//  renders, not widget rules.
//

import Foundation
import WidgetKit

/// One rendered moment. `date` is when the system should START showing it.
struct WindowEntry: TimelineEntry, Equatable {
    let date: Date
    /// Already ranked and truncated. The view chooses how many to show by
    /// family; it never re-sorts, because two surfaces sorting independently is
    /// how the widget and the app end up disagreeing about "the next window".
    let windows: [RankedWindow]
    /// AC2: distinguishes "you have no spots" from "your spots have no windows".
    /// Both render nothing, and they need different copy and different CTAs.
    let hasSpots: Bool

    var isEmpty: Bool { windows.isEmpty }
}

enum WindowTimeline {

    /// The widget's name for the system, and what the app asks it to redraw by.
    static let kind = "TideWindowNextWindow"

    /// AC1. 48 hours at 30-minute steps.
    static let horizon: TimeInterval = 48 * 3600
    static let step: TimeInterval = 30 * 60

    /// The most any family shows (AC3: medium shows three).
    static let maximumEntries = 3

    /// Builds the whole timeline in one pass.
    ///
    /// Every entry is ranked AT ITS OWN INSTANT, not once at `start`. That is
    /// the entire reason for a timeline rather than a single snapshot: a window
    /// that has ended by 14:00 must be gone from the 14:00 entry, and the
    /// ranking's own precondition (`endAt > now`) is what removes it. Ranking
    /// once and reusing the result would leave a finished window pinned to the
    /// Home Screen for up to two days.
    static func entries(
        from windows: [RankedWindow],
        start: Date,
        hasSpots: Bool,
        ranking: any RankingUseCase = WindowRankingUseCase()
    ) -> [WindowEntry] {
        var entries: [WindowEntry] = []
        var tick = start
        let end = start.addingTimeInterval(horizon)

        while tick <= end {
            let ranked = ranking.rank(windows, now: tick, horizon: horizon)
            entries.append(
                WindowEntry(
                    date: tick,
                    windows: Array(ranked.prefix(maximumEntries)),
                    hasSpots: hasSpots
                )
            )
            tick = tick.addingTimeInterval(step)
        }
        return entries
    }

    /// AC4: `tidewindow://window/{uuid}`, parsed by the app's existing
    /// `DeepLink`. The extension builds the URL rather than importing that type
    /// — `DeepLink` reaches `AppRoute`, which reaches SwiftUI.
    static func url(for window: RankedWindow) -> URL? {
        URL(string: "tidewindow://window/\(window.id.uuidString)")
    }

    /// AC2's CTA.
    static let addSpotURL = URL(string: "tidewindow://spot/add")

    /// Where a tap beside the rows goes. A row's `Link` covers only its text,
    /// which on the small widget leaves most of the tile outside it. With
    /// several rows there is no single answer, and the app opens on its list.
    static func tapURL(for entry: WindowEntry, showing rows: Int) -> URL? {
        if entry.isEmpty { return entry.hasSpots ? nil : addSpotURL }
        let shown = entry.windows.prefix(rows)
        return shown.count == 1 ? shown.first.flatMap(url(for:)) : nil
    }
}
