//
//  DomainTypesTests.swift
//  TideWindowTests
//
//  Phase 3 domain-layer guards. These are not placeholders: each one protects a
//  rule whose violation has a consequence outside the codebase.
//

import Foundation
import Testing
@testable import TideWindow

@Suite("Domain types")
struct DomainTypesTests {

    private func makeSpot(latitude: Double, longitude: Double) -> Spot {
        Spot(
            id: UUID(),
            name: "Cove B",
            latitude: latitude,
            longitude: longitude,
            status: .active,
            createdAt: Date(timeIntervalSince1970: 0),
            updatedAt: Date(timeIntervalSince1970: 0),
            sortIndex: 0,
            stationId: "9414815"
        )
    }

    /// R-1.1.2 / UT-102. MET Norway returns HTTP 403 for a coordinate carrying
    /// more than 4 decimals, and repeated non-compliance can escalate to a
    /// permanent block. This is a terms-of-service guard, not a rounding nicety.
    @Test("Forecast coordinates truncate to 4 decimal places")
    func forecastCoordinatesAreTruncated() {
        let spot = makeSpot(latitude: 37.819912345, longitude: -122.478356789)

        #expect(spot.forecastLatitude == 37.8199)
        #expect(spot.forecastLongitude == -122.4784)
    }

    @Test("Truncation leaves an already-short coordinate untouched")
    func truncationIsIdempotent() {
        let spot = makeSpot(latitude: 41.3654, longitude: -70.5153)

        #expect(spot.forecastLatitude == 41.3654)
        #expect(spot.forecastLongitude == -70.5153)
    }

    /// The full-precision pair is what gets stored and encrypted; only the
    /// derived pair may leave the device.
    @Test("Truncation does not mutate the stored precise coordinate")
    func storedCoordinateKeepsFullPrecision() {
        let spot = makeSpot(latitude: 37.819912345, longitude: -122.478356789)

        #expect(spot.latitude == 37.819912345)
        #expect(spot.longitude == -122.478356789)
    }

    /// R-2.1.1 step 5: 1800 s is inclusive. A boundary the derivation tests in
    /// Phase 4 will lean on (E02-F01 AC3).
    @Test("Minimum window duration is 30 minutes")
    func minimumWindowDuration() {
        #expect(TideWindow.minimumDuration == 1800)
    }

    /// §9.2: terminal states have no transitions out, and rows in one are purged
    /// after 30 days (R-4.2.2). Getting this set wrong would either purge live
    /// windows or leak storage.
    @Test("Exactly three window states are terminal")
    func terminalWindowStates() {
        #expect(WindowStatus.completed.isTerminal)
        #expect(WindowStatus.expired.isTerminal)
        #expect(WindowStatus.voided.isTerminal)

        #expect(WindowStatus.derived.isTerminal == false)
        #expect(WindowStatus.scored.isTerminal == false)
        #expect(WindowStatus.armed.isTerminal == false)
        #expect(WindowStatus.running.isTerminal == false)
    }

    /// §20.5 — a 403 from MET Norway means OUR request was non-compliant, so
    /// re-issuing it unchanged is futile and is itself TOS-relevant behaviour.
    /// It must never appear behind a Retry button.
    @Test("A rejected forecast is not retryable, an unavailable one is")
    func forecastRetryPolicy() {
        #expect(AppError.forecastRejected(reason: "missing User-Agent").isRetryable == false)
        #expect(AppError.forecastUnavailable.isRetryable)
    }

    @Test("Every error carries its PRD 9.4 code")
    func errorCodesAreStable() {
        #expect(AppError.networkUnavailable.code == "ERR-NET-001")
        #expect(AppError.noStationInRange(kilometers: 40).code == "ERR-GEO-001")
        #expect(AppError.windowAlreadyArmed(spotName: "Cove B").code == "ERR-LIV-002")
    }
}
