//
//  TimeZoneNameTests.swift
//  TideWindowTests
//
//  G46. PRD §20.6: times are the station's, "with the zone abbreviation shown
//  whenever it differs from the device zone". No screen showed it, so a reader
//  elsewhere took the coast's times for their own.
//

import Foundation
import Testing
@testable import TideWindow

@MainActor
@Suite("Naming the station's time zone")
struct TimeZoneNameTests {

    nonisolated private static let january = Date(timeIntervalSince1970: 1_800_000_000)
    nonisolated private static let july = Date(timeIntervalSince1970: 1_815_000_000)
    private static let pacific = zone("America/Los_Angeles")
    private static let vietnam = zone("Asia/Ho_Chi_Minh")

    private static func zone(_ id: String) -> TimeZone { TimeZone(identifier: id) ?? .gmt }

    private func ranked(at start: Date) -> RankedWindow {
        RankedWindow(
            window: TideWindow(
                id: UUID(), spotId: UUID(), startAt: start, endAt: start.addingTimeInterval(7200),
                midHeightMeters: 1, score: 82, verdict: .go, confidence: .full, status: .scored,
                tideFactor: 1, windFactor: 1, conditionFactor: 1, rationale: "", scoredAt: start
            ),
            spotName: "Bodega", timeZoneIdentifier: Self.pacific.identifier
        )
    }

    @Test("Named by season, and only where the clocks differ", arguments: [
        ("America/Los_Angeles", "Asia/Ho_Chi_Minh", january, "T PST"),
        ("America/Los_Angeles", "Asia/Ho_Chi_Minh", july, "T PDT"),
        ("America/Los_Angeles", "America/New_York", january, "T PST"),
        ("America/Los_Angeles", "America/Los_Angeles", july, "T"),
        // Two names for one clock.
        ("America/New_York", "America/Nassau", july, "T"),
        // The same clock in summer only.
        ("America/Los_Angeles", "America/Phoenix", july, "T"),
        ("America/Los_Angeles", "America/Phoenix", january, "T PST"),
        // No abbreviation in common use.
        ("Pacific/Guam", "Asia/Ho_Chi_Minh", january, "T GMT+10"),
    ])
    func naming(station: String, device: String, date: Date, expected: String) {
        #expect(Self.zone(station).naming("T", at: date, device: Self.zone(device)) == expected)
    }

    @Test("The list says it once per row, on screen and aloud")
    func listRow() {
        let away = WindowRow(ranked: ranked(at: Self.july), isFirst: true, deviceTimeZone: Self.vietnam)
        let home = WindowRow(ranked: ranked(at: Self.july), isFirst: true, deviceTimeZone: Self.pacific)
        let before = Self.july.addingTimeInterval(-60)

        #expect(away.when(now: before) == home.when(now: before) + " PDT")
        #expect(away.when(now: Self.july).hasSuffix(" PDT"), "an open window says it too")
        #expect(away.accessibilityValue(now: before).contains(" PDT"))
        #expect(home.accessibilityValue(now: before).contains("PDT") == false)
    }

    @Test("The widget says it")
    func widgetRow() {
        let window = ranked(at: Self.january)
        let home = WidgetWindowRow.when(window, device: Self.pacific)
        #expect(home.contains("PST") == false)
        #expect(WidgetWindowRow.when(window, device: Self.vietnam) == home + " PST")
    }

    @Test("The reading under the chart says it, on screen and aloud")
    func reading() {
        func reading(on device: TimeZone) -> MeasurementText {
            MeasurementText(
                value: "1.2", unit: "m", datum: "MLLW", predictedFor: Self.july,
                timeZoneIdentifier: Self.pacific.identifier, deviceTimeZone: device
            )
        }
        #expect(reading(on: Self.vietnam).timeCaptionForTesting?.hasSuffix(" PDT") == true)
        #expect(reading(on: Self.vietnam).accessibilityDescriptionForTesting.hasSuffix(" PDT"))
        #expect(reading(on: Self.pacific).timeCaptionForTesting?.contains("PDT") == false)
    }

    @Test("The chart says it")
    func chart() {
        let zone = Self.pacific.identifier
        let home = TideCurveCanvas.time(Self.july, zone: zone, device: Self.pacific)
        #expect(TideCurveCanvas.time(Self.july, zone: zone, device: Self.vietnam) == home + " PDT")
    }
}
