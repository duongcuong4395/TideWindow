//
//  StationBindingTests.swift
//  TideWindowTests
//
//  R-1.1.1 Station Binding by Proximity · UT-101.
//  Covers E01-F01 AC2 (OFFLINE) and AC3 (BOUNDARY).
//

import Foundation
import Testing
@testable import TideWindow

@Suite("Station binding — R-1.1.1")
struct StationBindingTests {

    private let sut = StationBindingUseCaseImpl()

    /// The pin PRD E01-F01 AC2 uses.
    private let ac2Pin = Coordinate(latitude: 37.8199, longitude: -122.4783)

    // MARK: - Distance

    /// R-1.1.1 fixes the formula AND the radius (haversine, 6,371,008.8 m).
    /// A different radius moves the 40 km boundary by metres, which is exactly
    /// the margin AC3 tests, so the constant is asserted rather than assumed.
    @Test("Earth radius matches the value R-1.1.1 names")
    func earthRadiusIsSpecified() {
        #expect(GreatCircle.earthRadiusMeters == 6_371_008.8)
    }

    @Test("Distance from a point to itself is zero")
    func zeroDistance() {
        #expect(GreatCircle.distanceMeters(from: ac2Pin, to: ac2Pin) == 0)
    }

    /// One degree of latitude is ~111.2 km on this sphere. A rough anchor that
    /// would catch a radians/degrees inversion, which is the classic haversine bug.
    @Test("One degree of latitude is about 111 km")
    func oneDegreeLatitude() {
        let a = Coordinate(latitude: 37.0, longitude: -122.0)
        let b = Coordinate(latitude: 38.0, longitude: -122.0)
        let km = GreatCircle.distanceMeters(from: a, to: b) / 1000

        #expect(km > 111.0 && km < 111.5)
    }

    // MARK: - Ranking

    /// ⚠️ This test deliberately contradicts the literal text of AC2.
    ///
    /// AC2 asserts the pin binds to "Point Bonita, CA (9414815) · 4.1 km".
    /// Against the real CO-OPS tide-prediction index: 9414815 does not exist,
    /// the real Point Bonita is 9414906 at 4.37 km, and it is NOT the nearest
    /// station — SAN FRANCISCO (Golden Gate) 9414290 is, at 1.86 km.
    ///
    /// R-1.1.1 says "Default selection = nearest". Making this test agree with
    /// AC2's prose would require breaking that rule for every real user, so the
    /// test asserts the RULE and the PRD prose is logged as needing correction
    /// (see .claude/agent-memory/known-issues.md).
    @Test("Nearest station wins, per R-1.1.1 — not the one AC2 names")
    func nearestStationIsDefault() throws {
        let candidates = try sut.candidates(
            for: ac2Pin, in: MockStationIndex.sanFranciscoApproaches, limit: 5
        )

        let nearest = try #require(candidates.first)
        #expect(nearest.station.id == "9414290")
        #expect(nearest.station.name == "SAN FRANCISCO (Golden Gate)")
        #expect(nearest.distanceMeters < 2_500)

        // Point Bonita is still offered — it is in the nearest five, which is
        // what step 2 presents — it is simply not the default.
        #expect(candidates.contains { $0.station.id == "9414906" })
    }

    @Test("Candidates are returned in ascending distance order")
    func candidatesAreSorted() throws {
        let candidates = try sut.candidates(
            for: ac2Pin, in: MockStationIndex.sanFranciscoApproaches, limit: 5
        )
        let distances = candidates.map(\.distanceMeters)

        #expect(distances == distances.sorted())
    }

    /// R-1.1.1: "Present the nearest 5."
    @Test("At most `limit` candidates are returned")
    func limitIsRespected() throws {
        let candidates = try sut.candidates(
            for: ac2Pin, in: MockStationIndex.sanFranciscoApproaches, limit: 3
        )
        #expect(candidates.count == 3)
    }

    // MARK: - AC3 BOUNDARY

    /// AC3, both sides. R-1.1.1's cap is `<=`, so exactly 40,000 m BINDS.
    /// An accidental `<` fails a spot the PRD says must succeed, and no other
    /// test in the suite would notice.
    @Test("Exactly 40,000 m binds; 40,001 m does not")
    func fortyKilometreBoundaryIsInclusive() throws {
        let origin = Coordinate(latitude: 0, longitude: 0)

        // Place stations due north at precise great-circle distances.
        let metresPerDegree = GreatCircle.distanceMeters(
            from: origin, to: Coordinate(latitude: 1, longitude: 0)
        )
        let atLimit = 40_000.0 / metresPerDegree
        let overLimit = 40_001.0 / metresPerDegree

        func station(at latitude: Double) -> Station {
            Station(id: "T", name: "Test", latitude: latitude, longitude: 0,
                    stationType: .harmonic, datum: "MLLW",
                    timeZoneIdentifier: "GMT", lastMetadataFetch: .distantPast)
        }

        let inside = try sut.candidates(for: origin, in: [station(at: atLimit)], limit: 5)
        #expect(inside.count == 1)
        #expect(inside[0].distanceMeters <= 40_000.5)

        #expect(throws: AppError.noStationInRange(kilometers: 40)) {
            _ = try sut.candidates(for: origin, in: [station(at: overLimit)], limit: 5)
        }
    }

    /// ERR-GEO-001. The spot is NOT discarded on failure — it stays editable and
    /// the recovery action is "Move the pin". The error carries the 40 so the
    /// copy cannot drift from the rule.
    @Test("No station within 40 km throws ERR-GEO-001")
    func noStationInRange() {
        #expect(throws: AppError.noStationInRange(kilometers: 40)) {
            _ = try sut.candidates(
                for: ac2Pin, in: MockStationIndex.noneInRange, limit: 5
            )
        }
    }

    @Test("An empty index throws rather than returning nothing silently")
    func emptyIndexThrows() {
        #expect(throws: AppError.noStationInRange(kilometers: 40)) {
            _ = try sut.candidates(for: ac2Pin, in: [], limit: 5)
        }
    }

    // MARK: - Validation

    @Test("An out-of-range coordinate fails validation, not distance ranking")
    func invalidCoordinateIsRejected() {
        let bad = Coordinate(latitude: 91, longitude: 0)
        #expect(bad.isValid == false)

        #expect(throws: AppError.self) {
            _ = try sut.candidates(
                for: bad, in: MockStationIndex.sanFranciscoApproaches, limit: 5
            )
        }
    }

    /// Two stations at an identical distance must not reorder between runs, or
    /// "the default is the nearest" becomes non-deterministic.
    @Test("Equal distances break ties by station id, stably")
    func equalDistancesAreOrderedStably() throws {
        func station(_ id: String) -> Station {
            Station(id: id, name: id, latitude: 1, longitude: 0,
                    stationType: .harmonic, datum: "MLLW",
                    timeZoneIdentifier: "GMT", lastMetadataFetch: .distantPast)
        }
        let origin = Coordinate(latitude: 1, longitude: 0)

        let first = try sut.candidates(for: origin, in: [station("B"), station("A")], limit: 5)
        let second = try sut.candidates(for: origin, in: [station("A"), station("B")], limit: 5)

        #expect(first.map(\.station.id) == ["A", "B"])
        #expect(first.map(\.station.id) == second.map(\.station.id))
    }
}

@Suite("Bundled station index")
struct BundledStationIndexTests {

    /// The snapshot must actually ship in the app bundle — E01-F01 AC2's
    /// no-network guarantee is impossible if it does not.
    @Test("The bundled snapshot loads and contains real stations")
    func snapshotLoads() async throws {
        let index = BundledStationIndex()
        let nearest = try await index.nearest(to: 37.8199, longitude: -122.4783, limit: 5)

        #expect(nearest.isEmpty == false)
        #expect(nearest.count <= 5)
        // Golden Gate is the nearest real prediction station to this pin.
        #expect(nearest.first?.id == "9414290")
    }

    @Test("Station lookup by id resolves from the snapshot")
    func lookupById() async throws {
        let index = BundledStationIndex()
        let station = try await index.station(id: "9414906")

        #expect(station.name.contains("Bonita"))
        // Point Bonita is SUBORDINATE, so R-1.2.1 capability degradation
        // applies: hilo only, interpolated curve, labelled as interpolated.
        #expect(station.stationType == .subordinate)
        #expect(station.supportsContinuousPredictions == false)
    }

    @Test("An unknown station id throws rather than returning a placeholder")
    func unknownIdThrows() async {
        let index = BundledStationIndex()
        await #expect(throws: AppError.predictionsUnavailable(stationId: "0000000")) {
            _ = try await index.station(id: "0000000")
        }
    }
}
