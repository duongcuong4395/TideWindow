//
//  WindowsViewLogicTests.swift
//  TideWindowTests
//
//  The decisions the Windows ledger makes that are NOT visible in a render:
//  where a day boundary falls when two spots sit in different time zones.
//
//  A render proves the composition; these prove the arithmetic under it. The
//  day header was the one place the two could disagree without either showing
//  it — a Maine window filed under a California date looks perfectly fine.
//

import Foundation
import Testing
@testable import TideWindow

@Suite("Windows ledger grouping — R-2.3.1")
struct WindowsViewLogicTests {

    /// 2026-08-08T04:00:00Z. In Los Angeles that is 21:00 on the 7th; in New
    /// York it is 00:00 on the 8th. The same instant, two different days —
    /// which is the whole reason the zone travels on the row.
    private let straddling = Date(timeIntervalSince1970: 1_786_161_600)

    private func ranked(_ offsetHours: Double, zone: String) -> RankedWindow {
        let start = straddling.addingTimeInterval(offsetHours * 3600)
        return RankedWindow(
            window: TideWindow(
                id: UUID(), spotId: UUID(),
                startAt: start, endAt: start.addingTimeInterval(7200),
                midHeightMeters: 1, score: 50, verdict: .marginal,
                confidence: .full, status: .scored,
                tideFactor: 1, windFactor: 1, conditionFactor: 1,
                rationale: "", scoredAt: .distantPast
            ),
            spotName: "S",
            timeZoneIdentifier: zone
        )
    }

    @Test("The first row always opens a day")
    func firstRowStartsADay() {
        let rows = [ranked(0, zone: "America/Los_Angeles")]
        #expect(WindowsView.startsNewDay(at: 0, in: rows) == true)
    }

    @Test("Two windows on the same local day share one header")
    func sameDayHasOneHeader() {
        let rows = [
            ranked(8, zone: "America/Los_Angeles"),   // 05:00 local, 8th
            ranked(14, zone: "America/Los_Angeles"),  // 11:00 local, 8th
        ]
        #expect(WindowsView.startsNewDay(at: 1, in: rows) == false)
    }

    @Test("Crossing local midnight opens a new day")
    func midnightOpensADay() {
        let rows = [
            ranked(2, zone: "America/Los_Angeles"),   // 23:00 local, 7th
            ranked(4, zone: "America/Los_Angeles"),   // 01:00 local, 8th
        ]
        #expect(WindowsView.startsNewDay(at: 1, in: rows) == true)
    }

    /// The reason the zone is carried on the row rather than read from the
    /// device: at this instant Los Angeles is still on the 7th while New York
    /// has just reached the 8th, so the SAME moment belongs to different days.
    /// Grouping by device time would file one of them under the wrong date, and
    /// the day header is what tells a user whether a window is tonight or
    /// tomorrow morning.
    @Test("Two spots in different zones are compared in their own zones")
    func differentZonesDisagreeAboutTheDay() {
        let rows = [
            ranked(0, zone: "America/Los_Angeles"),   // 21:00 local, 7th
            ranked(0, zone: "America/New_York"),      // 00:00 local, 8th
        ]
        #expect(
            WindowsView.startsNewDay(at: 1, in: rows) == true,
            "same instant, different calendar day in each spot's own zone"
        )
    }

    @Test("An unknown time zone identifier falls back to GMT rather than crashing")
    func unknownZoneFallsBack() {
        let row = ranked(0, zone: "Mars/Olympus_Mons")
        #expect(row.timeZone == .gmt)
    }
}
