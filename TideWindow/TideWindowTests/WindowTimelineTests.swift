//
//  WindowTimelineTests.swift
//  TideWindowTests
//
//  E03-F02 AC1 · AC2 · AC3 · AC4 · AC5. R-2.3.1 · R-2.5.2.
//

import Foundation
import SwiftUI
import Testing
import WidgetKit
@testable import TideWindow

@Suite("Widget timeline — E03-F02")
struct WindowTimelineTests {

    private let epoch = Date(timeIntervalSince1970: 1_786_000_000)

    private func ranked(
        offsetHours: Double, durationHours: Double = 2, score: Int,
        status: WindowStatus = .scored, confidence: WindowConfidence = .full,
        spot: String = "Bodega Head", zone: String = "America/Los_Angeles"
    ) -> RankedWindow {
        let start = epoch.addingTimeInterval(offsetHours * 3600)
        return RankedWindow(
            window: TideWindow(
                id: UUID(), spotId: UUID(), startAt: start,
                endAt: start.addingTimeInterval(durationHours * 3600),
                midHeightMeters: 1.0, score: score, verdict: .go,
                confidence: confidence, status: status,
                tideFactor: 1, windFactor: 1, conditionFactor: 1,
                rationale: "", scoredAt: start
            ),
            spotName: spot, timeZoneIdentifier: zone
        )
    }

    // MARK: - AC1

    /// "Timeline entries every 30 minutes out to 48 hours."
    @Test("Entries are every 30 minutes across a 48-hour horizon")
    func entryCadenceAndHorizon() {
        let entries = WindowTimeline.entries(
            from: [ranked(offsetHours: 1, score: 80)], start: epoch, hasSpots: true
        )

        // 48 h at 30-minute steps, inclusive of both ends.
        #expect(entries.count == 97)
        #expect(entries.first?.date == epoch)
        #expect(entries.last?.date == epoch.addingTimeInterval(48 * 3600))

        let gaps = Set(zip(entries, entries.dropFirst()).map {
            $1.date.timeIntervalSince($0.date)
        })
        #expect(gaps == [1800], "a single uniform 30-minute step")
    }

    /// The reason a timeline exists rather than a snapshot: a window that has
    /// ended must be GONE from later entries. Ranking once at `start` and
    /// reusing the result would pin a finished window to the Home Screen for up
    /// to two days — and nothing in the widget would ever correct it, because
    /// the system, not the app, decides when to ask again.
    @Test("A window that has ended disappears from later entries")
    func endedWindowsDropOut() {
        let entries = WindowTimeline.entries(
            from: [ranked(offsetHours: 1, durationHours: 2, score: 90)],
            start: epoch, hasSpots: true
        )

        let atStart = try? #require(entries.first)
        #expect(atStart?.windows.isEmpty == false, "the window is still ahead at t=0")

        // The window runs 01:00–03:00. The 04:00 entry is index 8.
        let afterItEnds = entries[8]
        #expect(afterItEnds.date == epoch.addingTimeInterval(4 * 3600))
        #expect(afterItEnds.windows.isEmpty, "it ended an hour ago")
    }

    // MARK: - AC3

    /// The view slices by family, so the timeline must carry enough for the
    /// largest supported family and no more — three.
    @Test("Each entry carries at most three windows, in ranked order")
    func entriesCarryTopThree() {
        let windows = [
            ranked(offsetHours: 1, score: 40, spot: "D"),
            ranked(offsetHours: 1, score: 90, spot: "A"),
            ranked(offsetHours: 1, score: 70, spot: "B"),
            ranked(offsetHours: 1, score: 55, spot: "C"),
        ]
        let entry = WindowTimeline.entries(from: windows, start: epoch, hasSpots: true)[0]

        #expect(entry.windows.count == 3)
        #expect(entry.windows.map(\.spotName) == ["A", "B", "C"])
    }

    /// R-2.3.1's pin, carried into the widget. The user committed to this
    /// window; a widget that ranks it below a better-scoring one is the app
    /// arguing with a decision it asked them to make — on their Home Screen.
    @Test("An armed window is pinned to the top of every entry")
    func armedWindowIsPinned() {
        let windows = [
            ranked(offsetHours: 2, score: 95, spot: "Higher scoring"),
            ranked(offsetHours: 3, score: 30, status: .armed, spot: "Armed"),
        ]
        let entry = WindowTimeline.entries(from: windows, start: epoch, hasSpots: true)[0]
        #expect(entry.windows.first?.spotName == "Armed")
    }

    // MARK: - AC2

    /// Two different nothings. `hasSpots` is what separates "add your first
    /// spot" from "the sea is not cooperating" — and sending the second user to
    /// the add-spot screen tells them to fix a problem they do not have.
    @Test("An empty timeline still distinguishes 'no spots' from 'no windows'")
    func emptyStatesAreDistinguishable() {
        let noSpots = WindowTimeline.entries(from: [], start: epoch, hasSpots: false)[0]
        #expect(noSpots.isEmpty)
        #expect(noSpots.hasSpots == false)

        let noWindows = WindowTimeline.entries(from: [], start: epoch, hasSpots: true)[0]
        #expect(noWindows.isEmpty)
        #expect(noWindows.hasSpots, "this user has spots; do not tell them to add one")
    }

    // MARK: - AC4

    @Test("Each window deep-links to tidewindow://window/{uuid}")
    func deepLinkMatchesTheDocumentedScheme() throws {
        let window = ranked(offsetHours: 1, score: 80)
        let url = try #require(WindowTimeline.url(for: window))

        #expect(url.absoluteString == "tidewindow://window/\(window.id.uuidString)")

        // The app's own parser must accept what the widget emits, and carry the
        // SAME id through. Two halves of one contract written in two targets is
        // exactly where a scheme drifts — and this one already drifted once:
        // `.spotDetail(spotId: id, focusWindow: id)` put a window's UUID in the
        // spot slot, producing a dead link observable only in production.
        let resolution = DeepLink.resolve(url, hasCompletedOnboarding: true)
        guard case .needsWindowLookup(let windowId, _) = resolution else {
            Issue.record("widget URL did not resolve to a window lookup: \(resolution)")
            return
        }
        #expect(windowId == window.id)
    }

    /// AC2's CTA has to land somewhere real. A `.fallback` would still "work"
    /// — §17.3 sends unknown URLs to a sensible root — which is precisely why
    /// asserting merely that it resolves would prove nothing.
    @Test("The add-spot CTA resolves to a real route, not the fallback")
    func addSpotLinkResolves() throws {
        let url = try #require(WindowTimeline.addSpotURL)
        let resolution = DeepLink.resolve(url, hasCompletedOnboarding: true)
        if case .fallback = resolution {
            Issue.record("AC2's CTA fell through to the unknown-URL fallback")
        }
    }

    // MARK: - AC5

    /// A `.tideOnly` score is a different claim from a full one. The timeline
    /// must carry the confidence through untouched, because the widget has no
    /// room to explain and the marker is the entire disclosure.
    @Test("Partial confidence survives into the entry")
    func partialConfidenceIsCarried() {
        let entry = WindowTimeline.entries(
            from: [ranked(offsetHours: 1, score: 80, confidence: .tideOnly)],
            start: epoch, hasSpots: true
        )[0]
        #expect(entry.windows.first?.window.confidence == .tideOnly)
    }

    /// R-2.3.1's day grouping is in the SPOT'S station zone, and the widget
    /// renders times from it. A user in California with a spot in Maine would
    /// otherwise read a 06:00 window as 03:00.
    @Test("The station time zone travels with the window")
    func timeZoneIsCarried() {
        let entry = WindowTimeline.entries(
            from: [ranked(offsetHours: 1, score: 80, zone: "America/New_York")],
            start: epoch, hasSpots: true
        )[0]
        #expect(entry.windows.first?.timeZoneIdentifier == "America/New_York")
    }
}

@Suite("Widget row count — E03-F02 AC3")
struct WidgetRowCountTests {

    /// AC3, at default type.
    @Test("Small shows one, medium shows three")
    func defaultSizes() {
        for size in DynamicTypeSize.allCases where !size.isAccessibilitySize {
            #expect(WindowWidgetView.rowCount(family: .systemSmall, dynamicTypeSize: size) == 1)
            #expect(WindowWidgetView.rowCount(family: .systemMedium, dynamicTypeSize: size) == 3)
        }
    }

    /// A widget tile is a fixed canvas the host CLIPS. At AX5 a 170pt medium
    /// tile fits one row — three put the third outside the tile entirely, and
    /// two still cut the second row's time and score off at the edge. One whole
    /// row beats two sliced ones.
    @Test("Accessibility sizes show one row, whatever the family")
    func accessibilitySizesFitOneRow() {
        for size in DynamicTypeSize.allCases where size.isAccessibilitySize {
            #expect(
                WindowWidgetView.rowCount(family: .systemMedium, dynamicTypeSize: size) == 1,
                "\(size): three rows do not fit in a 170pt tile"
            )
        }
    }
}
