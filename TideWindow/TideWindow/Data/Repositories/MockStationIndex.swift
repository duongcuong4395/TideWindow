//
//  MockStationIndex.swift
//  TideWindow
//
//  Created alongside the implementation, in the same commit, per the Phase 4
//  Data-layer gate (protocol method count == impl count == mock count).
//
//  The default fixture set is REAL CO-OPS data for the San Francisco approaches,
//  taken from the bundled snapshot — not invented coordinates. A fabricated
//  station coordinate would make every distance assertion in the test suite
//  agree with itself and disagree with the world.
//

import Foundation

actor MockStationIndex: StationIndex {
    var stations: [Station]
    var refreshCallCount = 0
    var errorToThrow: AppError?

    init(stations: [Station] = MockStationIndex.sanFranciscoApproaches) {
        self.stations = stations
    }

    func nearest(to latitude: Double, longitude: Double, limit: Int) async throws -> [Station] {
        if let errorToThrow { throw errorToThrow }
        let candidates = try StationBindingUseCaseImpl().candidates(
            for: Coordinate(latitude: latitude, longitude: longitude),
            in: stations,
            limit: limit
        )
        return candidates.map(\.station)
    }

    func station(id: String) async throws -> Station {
        if let errorToThrow { throw errorToThrow }
        guard let match = stations.first(where: { $0.id == id }) else {
            throw AppError.predictionsUnavailable(stationId: id)
        }
        return match
    }

    func refreshIndex() async throws {
        refreshCallCount += 1
        if let errorToThrow { throw errorToThrow }
    }

    // MARK: - Fixtures

    private static func station(
        _ id: String, _ name: String, _ lat: Double, _ lng: Double, _ kind: StationType
    ) -> Station {
        Station(
            id: id, name: name, latitude: lat, longitude: lng,
            stationType: kind, datum: "MLLW",
            timeZoneIdentifier: "America/Los_Angeles",
            lastMetadataFetch: .distantPast
        )
    }

    /// Real stations, real coordinates, from the bundled CO-OPS snapshot.
    static let sanFranciscoApproaches: [Station] = [
        station("9414290", "SAN FRANCISCO (Golden Gate)", 37.8063, -122.4659, .harmonic),
        station("9414806", "Sausalito", 37.8467, -122.4783, .subordinate),
        station("9414906", "Point Bonita, Bonita Cove", 37.8183, -122.5280, .subordinate),
        station("9414819", "Sausalito, Corps of Engineers Dock", 37.8650, -122.4783, .subordinate),
        station("9415020", "Point Reyes", 37.9967, -122.9767, .harmonic),
    ]

    /// A single station placed far offshore, for exercising ERR-GEO-001.
    static let noneInRange: [Station] = [
        station("9999999", "Deliberately Distant", 0.0, 0.0, .harmonic)
    ]
}
