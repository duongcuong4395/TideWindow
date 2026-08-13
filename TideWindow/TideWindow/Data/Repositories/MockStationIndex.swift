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
        station("9415020", "Point Reyes", 37.9942, -122.9736, .subordinate),
        // The stations the FIXTURE spots genuinely bind to. Real ids and real
        // coordinates from the bundled CO-OPS snapshot, each within R-1.1.1's
        // 40 km radius of its spot — the fixture previously bound every spot to
        // San Francisco at up to 76 km, a binding `StationBindingUseCaseImpl`
        // would refuse to create, so the rendered screen showed an impossible
        // state.
        station("9415320", "Reynolds, Tomales Bay", 38.1467, -122.8830, .subordinate),
        station("9415469", "Tomales Bay entrance", 38.2283, -122.9770, .subordinate),
        station("9415625", "Bodega Harbor entrance", 38.3083, -123.0550, .subordinate),
    ]

    /// A single station placed far offshore, for exercising ERR-GEO-001.
    static let noneInRange: [Station] = [
        station("9999999", "Deliberately Distant", 0.0, 0.0, .harmonic)
    ]
}
