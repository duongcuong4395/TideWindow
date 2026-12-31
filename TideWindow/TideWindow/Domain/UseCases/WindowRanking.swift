//
//  WindowRanking.swift
//  TideWindow
//
//  R-2.3.1 Ranked Ordering · UT-205.
//
//  The Windows tab is the North Star surface, and this decides what sits at the
//  top of it. §5.4 says the top row must be identifiable as "the answer" by bar
//  length, weight and position alone — position is this function.
//

import Foundation

/// A window paired with the spot it belongs to, because ranking needs the spot
/// NAME for its third tiebreak and the view needs it to render the row.
struct RankedWindow: Equatable, Sendable, Identifiable {
    let window: TideWindow
    let spotName: String

    /// R-2.3.1: "Group visually by calendar day in the SPOT'S STATION time
    /// zone, but the sort is global, not per-day."
    ///
    /// Carried on the row rather than read from the device at render time. A
    /// user in California planning a spot in Maine would otherwise see windows
    /// filed under the wrong day — and the day header is what tells them
    /// whether a window is tomorrow morning or tonight.
    let timeZoneIdentifier: String

    var id: UUID { window.id }

    var timeZone: TimeZone {
        TimeZone(identifier: timeZoneIdentifier) ?? .gmt
    }

    /// What the day header names. One that began last night and is still open
    /// belongs to today.
    func day(now: Date) -> Date { window.isOpen(at: now) ? now : window.startAt }

    init(window: TideWindow, spotName: String, timeZoneIdentifier: String = "GMT") {
        self.window = window
        self.spotName = spotName
        self.timeZoneIdentifier = timeZoneIdentifier
    }
}

protocol RankingUseCase: Sendable {
    func rank(_ windows: [RankedWindow], now: Date, horizon: TimeInterval) -> [RankedWindow]
}

struct WindowRankingUseCase: RankingUseCase {

    func rank(_ windows: [RankedWindow], now: Date, horizon: TimeInterval) -> [RankedWindow] {
        let horizonEnd = now.addingTimeInterval(horizon)

        let visible = windows.filter { ranked in
            let window = ranked.window
            // R-2.3.1 pre-condition: only scored, armed or running windows that
            // have not finished. A window whose endAt has passed is history, and
            // showing it would put a decision the user can no longer act on at
            // the top of a screen whose whole job is the next decision.
            guard window.endAt > now, window.startAt < horizonEnd else { return false }
            switch window.status {
            case .scored, .armed, .running: return true
            case .derived, .completed, .expired, .voided: return false
            }
        }

        let sorted = visible.sorted(by: Self.isOrderedBefore)

        // R-2.3.1 exception: an armed or running window is PINNED to position 1
        // regardless of score. The user committed to it; demoting their own
        // commitment below a better-scoring window would be the app arguing with
        // a decision it asked them to make.
        // Split with an explicit predicate: the inline compound conditions
        // exceeded the Swift type checker's budget.
        func isCommitted(_ ranked: RankedWindow) -> Bool {
            ranked.window.status == .armed || ranked.window.status == .running
        }

        let armed: [RankedWindow] = sorted.filter(isCommitted)
        let rest: [RankedWindow] = sorted.filter { isCommitted($0) == false }

        return armed + rest
    }

    /// The four-key total order from R-2.3.1.
    ///
    /// The `id` tiebreak is not decoration: without a total order, two windows
    /// identical on every other key can swap places between renders, and
    /// `sorted(by:)` is not guaranteed stable. On a list that re-sorts on every
    /// refresh that shows up as rows twitching for no reason — and worse, as a
    /// non-deterministic "top window" for the widget and the Live Activity.
    static func isOrderedBefore(_ lhs: RankedWindow, _ rhs: RankedWindow) -> Bool {
        if lhs.window.score != rhs.window.score {
            return lhs.window.score > rhs.window.score          // 1. score, descending
        }
        if lhs.window.startAt != rhs.window.startAt {
            return lhs.window.startAt < rhs.window.startAt      // 2. sooner first
        }
        // 3. locale-aware, case-insensitive — "ås" must sort where a reader
        // expects, not by code point.
        let names = lhs.spotName.localizedCaseInsensitiveCompare(rhs.spotName)
        if names != .orderedSame {
            return names == .orderedAscending
        }
        return lhs.window.id.uuidString < rhs.window.id.uuidString   // 4. total order
    }
}
