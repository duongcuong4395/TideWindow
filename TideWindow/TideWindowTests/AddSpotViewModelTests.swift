//
//  AddSpotViewModelTests.swift
//  TideWindowTests
//
//  E01-F01 acceptance criteria that live in the ViewModel:
//    AC2  OFFLINE          — binding completes with no network
//    AC3  BOUNDARY         — covered in StationBindingTests
//    AC4  CONCURRENT       — double-tap writes exactly one Spot
//    AC5  PERMISSION       — denied location does not block the flow
//    AC6  ERROR_RECOVERY   — a failed bind keeps the spot editable
//    R-4.1.1               — free-tier cap routes to the paywall
//

import Foundation
import Testing
@testable import TideWindow

@MainActor
@Suite("AddSpotViewModel — E01-F01")
struct AddSpotViewModelTests {

    /// The pin from AC2.
    private let pin = Coordinate(latitude: 37.8199, longitude: -122.4783)

    private func makeSUT(
        stations: [Station] = MockStationIndex.sanFranciscoApproaches,
        existingSpots: [Spot] = [],
        entitlement: Entitlement = .pro
    ) -> (AddSpotViewModel, MockSpotRepository) {
        let repository = MockSpotRepository(spots: existingSpots)
        let sut = AddSpotViewModel(
            stationIndex: MockStationIndex(stations: stations),
            spotRepository: repository,
            ruleRepository: MockRuleRepository(),
            entitlement: MockEntitlementService(entitlement: entitlement),
            clock: FixedClock(at: Date(timeIntervalSince1970: 1_786_000_000))
        )
        return (sut, repository)
    }

    private func makeSpot(_ name: String, status: SpotStatus) -> Spot {
        Spot(id: UUID(), name: name, latitude: 37.8, longitude: -122.4,
             status: status, createdAt: .distantPast, updatedAt: .distantPast,
             sortIndex: 0, stationId: "9414290")
    }

    // MARK: - AC2 OFFLINE

    /// Binding reads the bundled index only, so it completes with no network.
    /// The default selection is the NEAREST station (R-1.1.1) — see
    /// StationBindingTests for why that contradicts AC2's prose.
    @Test("Binding selects the nearest station and advances to step 2")
    func bindingSelectsNearest() async {
        let (sut, _) = makeSUT()
        sut.coordinate = pin

        await sut.bindStation()

        #expect(sut.step == .confirmStation)
        #expect(sut.selectedStationId == "9414290")
        #expect(sut.candidates.count == 5)
        #expect(sut.lastError == nil)
    }

    // MARK: - AC4 CONCURRENT

    /// "Given the user taps Next twice within 100 ms, Then exactly one Spot row
    /// is written." Both calls are launched before either is awaited, which is
    /// the closest a unit test gets to two taps in the same run loop.
    @Test("Double-tapping save writes exactly one Spot")
    func doubleTapWritesOneSpot() async {
        let (sut, repository) = makeSUT()
        sut.coordinate = pin
        sut.name = "Cove B"
        await sut.bindStation()

        async let first = sut.save()
        async let second = sut.save()
        let outcomes = await [first, second]

        let saveCount = await repository.saveCallCount
        #expect(saveCount == 1, "AC4: exactly one Spot row must be written")

        let spots = await repository.spots
        #expect(spots.count == 1)

        // The losing call returns nil rather than a duplicate success, so the
        // View can tell "already in flight" from "saved".
        #expect(outcomes.compactMap { $0 }.count == 1)
    }

    /// The in-flight guard must RELEASE. `isSubmitting` is cleared by `defer`,
    /// so a later, legitimate save proceeds — a guard that latched would leave
    /// the button permanently disabled after the first tap, which no other test
    /// here would catch.
    ///
    /// (An earlier version of this test tried to assert the guard's synchrony by
    /// racing `Task { save() }` against a direct `save()`. That depends on task
    /// start ordering, which is not guaranteed, so it failed for a reason that
    /// had nothing to do with the behaviour under test. The invariant it was
    /// reaching for — exactly one write from two concurrent taps — is proven
    /// above by `doubleTapWritesOneSpot`.)
    @Test("The in-flight guard releases, so a later save still works")
    func submissionGuardReleases() async {
        let (sut, repository) = makeSUT()
        sut.coordinate = pin
        sut.name = "Cove B"
        await sut.bindStation()

        _ = await sut.save()
        #expect(sut.isSubmitting == false, "the guard must not latch")

        _ = await sut.save()
        let saveCount = await repository.saveCallCount
        #expect(saveCount == 2, "a second, non-concurrent save must be allowed")
    }

    // MARK: - R-4.1.1 free-tier cap

    @Test("A free user at 3 active spots is routed to the paywall, not saved")
    func freeTierCapBlocksSave() async {
        let existing = [
            makeSpot("One", status: .active),
            makeSpot("Two", status: .active),
            makeSpot("Three", status: .unbound),
        ]
        let (sut, repository) = makeSUT(existingSpots: existing, entitlement: .free)
        sut.coordinate = pin
        sut.name = "Fourth"
        await sut.bindStation()

        let outcome = await sut.save()

        guard case .blockedByEntitlement = outcome else {
            Issue.record("expected .blockedByEntitlement, got \(String(describing: outcome))")
            return
        }
        let saveCount = await repository.saveCallCount
        #expect(saveCount == 0, "the blocked save must not write")
    }

    /// R-4.1.3: a downgrade ARCHIVES rather than deletes, and archived spots are
    /// retained. They must not count against the cap, or a returning free user
    /// is locked out of a slot they are entitled to.
    @Test("Archived spots do not count against the free-tier cap")
    func archivedSpotsDoNotCountTowardCap() async {
        let existing = [
            makeSpot("One", status: .active),
            makeSpot("Two", status: .active),
            makeSpot("Old", status: .archived),
            makeSpot("Older", status: .archived),
        ]
        let (sut, repository) = makeSUT(existingSpots: existing, entitlement: .free)
        sut.coordinate = pin
        sut.name = "Third active"
        await sut.bindStation()

        let outcome = await sut.save()

        guard case .saved = outcome else {
            Issue.record("expected .saved, got \(String(describing: outcome))")
            return
        }
        let saveCount = await repository.saveCallCount
        #expect(saveCount == 1)
    }

    @Test("A Pro user is not capped")
    func proTierIsUncapped() async {
        let existing = (1...9).map { makeSpot("Spot \($0)", status: .active) }
        let (sut, _) = makeSUT(existingSpots: existing, entitlement: .pro)
        sut.coordinate = pin
        sut.name = "Tenth"
        await sut.bindStation()

        let outcome = await sut.save()

        guard case .saved = outcome else {
            Issue.record("expected .saved, got \(String(describing: outcome))")
            return
        }
    }

    // MARK: - AC5 PERMISSION

    /// Derivation and binding depend only on the placed coordinate, never on
    /// CLLocationManager, so a denied permission must not block the flow.
    @Test("Binding succeeds with location permission denied")
    func bindingWorksWithoutLocationPermission() async {
        let (sut, _) = makeSUT()
        sut.isLocationAuthorised = false
        sut.coordinate = pin

        await sut.bindStation()

        #expect(sut.step == .confirmStation)
        #expect(sut.lastError == nil)
    }

    // MARK: - AC6 ERROR_RECOVERY / ERR-GEO-001

    /// The spot must stay editable — the flow does NOT advance, and the error
    /// carries the 40 so the copy cannot drift from the rule.
    @Test("No station in range keeps the flow on step 1 and never discards the pin")
    func noStationInRangeKeepsSpotEditable() async {
        let (sut, _) = makeSUT(stations: MockStationIndex.noneInRange)
        sut.coordinate = pin
        sut.name = "Inland"

        await sut.bindStation()

        #expect(sut.step == .placeSpot)
        #expect(sut.lastError == .noStationInRange(kilometers: 40))
        #expect(sut.coordinate == pin, "the pin must survive the failure")
        #expect(sut.name == "Inland")
    }

    @Test("Binding with no pin placed reports validation, not a crash")
    func bindingWithoutPin() async {
        let (sut, _) = makeSUT()

        await sut.bindStation()

        #expect(sut.step == .placeSpot)
        #expect(sut.lastError != nil)
    }

    // MARK: - AC9 UNSAVED_CHANGES

    @Test("isDirty tracks whether the sheet may be dismissed freely")
    func dirtyTracking() async {
        let (sut, _) = makeSUT()
        #expect(sut.isDirty == false)

        sut.name = "C"
        #expect(sut.isDirty)
    }

    // MARK: - Saved shape

    @Test("A saved spot is active, bound, and truncates its forecast coordinate")
    func savedSpotShape() async {
        let (sut, _) = makeSUT()
        sut.coordinate = Coordinate(latitude: 37.819912345, longitude: -122.478356789)
        sut.name = "  Cove B  "
        await sut.bindStation()

        let outcome = await sut.save()

        guard case .saved(let spot) = outcome else {
            Issue.record("expected .saved, got \(String(describing: outcome))")
            return
        }
        #expect(spot.status == .active)
        #expect(spot.stationId == "9414290")
        #expect(spot.name == "Cove B", "surrounding whitespace is trimmed")
        // R-1.1.2 — full precision stored, 4 dp derived for MET Norway.
        #expect(spot.latitude == 37.819912345)
        #expect(spot.forecastLatitude == 37.8199)
    }
}
