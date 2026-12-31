//
//  StationTimeZoneTests.swift
//  TideWindowTests
//
//  G24. Stations had a fixed UTC offset for a time zone, so from March to
//  November every time in the app was an hour early wherever clocks change.
//

import Foundation
import SwiftData
import Testing
@testable import TideWindow

@Suite("Times are the station's own — PRD §20.6")
struct StationTimeZoneTests {

    private let index = BundledStationIndex()
    private let january = Date(timeIntervalSince1970: 1_800_000_000)  // 15 January 2027
    private let july = Date(timeIntervalSince1970: 1_815_000_000)  // 7 July 2027

    private func hours(_ zone: TimeZone, _ date: Date) -> Double {
        Double(zone.secondsFromGMT(for: date)) / 3600
    }

    @Test("Clocks change where the station's do", arguments: [
        ("9414290", -8.0, -7.0),  // San Francisco
        ("8518750", -5.0, -4.0),  // The Battery, New York
        ("8729108", -6.0, -5.0),  // Panama City, Florida: Central
        ("8728690", -5.0, -4.0),  // Apalachicola, Florida: Eastern
        ("1611400", -10.0, -10.0),  // Nawiliwili, Hawaii: no daylight saving
        ("9461380", -10.0, -9.0),  // Adak, Alaska
        ("9455920", -9.0, -8.0),  // Anchorage, Alaska
        ("1630000", 10.0, 10.0),  // Guam
    ])
    func followsLocalClocks(id: String, winter: Double, summer: Double) async throws {
        let zone = try #require(TimeZone(identifier: try await index.station(id: id).timeZoneIdentifier))
        #expect(hours(zone, january) == winter)
        #expect(hours(zone, july) == summer)
    }

    /// An identifier the system does not know falls back to GMT without a word.
    @Test("The system knows every station's zone, and none is a bare offset")
    func everyZoneIsKnown() async throws {
        let all = try await index.nearest(to: 37.8, longitude: -122.5, limit: 10_000)
        #expect(all.count > 3000)

        let zones = Set(all.map(\.timeZoneIdentifier))
        #expect(zones.filter { TimeZone(identifier: $0) == nil } == [])
        #expect(zones.filter { $0.hasPrefix("GMT") } == [])
    }

    // MARK: - Stations saved before the correction

    private func saved(_ zone: String) async throws -> (container: ModelContainer, spot: Spot, station: Station) {
        let container = try AppDatabase.makeInMemoryContainer()
        let station = try await index.station(id: "9414290")
        var old = station
        old.timeZoneIdentifier = zone
        let spot = FixtureData.spots(from: january)[0]
        try await SwiftDataSpotRepository(modelContainer: container).save(spot, station: old)
        return (container, spot, station)
    }

    private func savedZone(_ container: ModelContainer) throws -> String? {
        try ModelContext(container).fetch(FetchDescriptor<PersistedSpot>()).first?.station?.timeZoneIdentifier
    }

    /// The widget reads the saved copy and has no index to look in.
    @Test("A saved station takes the corrected zone at launch, once")
    func savedStationIsCorrected() async throws {
        let (container, _, _) = try await saved("GMT-8")
        let spots = SwiftDataSpotRepository(modelContainer: container)

        #expect(await spots.updateStations(from: index))
        #expect(try savedZone(container) == "America/Los_Angeles")
        #expect(await spots.updateStations(from: index) == false, "nothing left to correct")
    }

    @Test("Saving a spot again corrects its station too")
    func savingCorrectsTheStation() async throws {
        let (container, spot, station) = try await saved("GMT-8")
        try await SwiftDataSpotRepository(modelContainer: container).save(spot, station: station)
        #expect(try savedZone(container) == "America/Los_Angeles")
    }
}
