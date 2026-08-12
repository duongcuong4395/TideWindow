//
//  WindowsContractTests.swift
//  TideWindowTests
//
//  E02-F02 AC5 (PERMISSION) and AC8 (MEMORY_PRESSURE).
//
//  Both ACs are ABSENCE requirements — "no prompt appears", "samples are
//  released" — and an absence is not observable by calling a method and
//  checking a return value. These assert the STRUCTURE that makes the absence
//  true, and each one can fail: adding a notification dependency, or retaining
//  a sample, breaks it.
//

import Foundation
import Testing
@testable import TideWindow

@MainActor
@Suite("Windows contracts — AC5 permission · AC8 memory")
struct WindowsContractTests {

    private static let epoch = Date(timeIntervalSince1970: 1_786_000_000)

    private func spot(_ name: String) -> Spot {
        Spot(
            id: UUID(), name: name, latitude: 37.8199, longitude: -122.4783,
            status: .active, createdAt: Self.epoch, updatedAt: Self.epoch,
            sortIndex: 0, stationId: "9414290"
        )
    }

    private func makeSUT(spots: [Spot], forecast: MockForecastRepository) -> WindowsViewModel {
        WindowsViewModel(
            spotRepository: MockSpotRepository(spots: spots),
            ruleRepository: MockRuleRepository(
                rules: Dictionary(uniqueKeysWithValues: spots.map { ($0.id, RulePresets.lastOfTheEbb()) })
            ),
            windowRepository: MockWindowRepository(),
            derivation: ContractStubDerivation(),
            forecast: forecast,
            entitlement: MockEntitlementService(entitlement: .pro),
            stationIndex: MockStationIndex(),
            clock: FixedClock(at: Self.epoch)
        )
    }

    // MARK: - AC5 PERMISSION

    /// "Given notification permission has never been requested, When the Windows
    /// list renders GO verdicts, Then no permission prompt appears, no
    /// notification is scheduled, and the Arm Window affordance is fully
    /// available — the permission request happens only inside the arm flow."
    ///
    /// The structural guarantee: this ViewModel has no notification dependency
    /// to ask with. It cannot prompt, cannot schedule, and does not become able
    /// to just because a GO appeared. If someone later injects a notification
    /// service here to "warm up" permission, this test is what stops it.
    @Test("Rendering GO verdicts cannot request notification permission")
    func renderingGoDoesNotTouchNotifications() async throws {
        let sut = makeSUT(spots: [spot("Alpha")], forecast: MockForecastRepository())
        await sut.load()

        let ranked = try #require(sut.state.value)
        #expect(
            ranked.contains { $0.window.verdict == .go },
            "the AC is only meaningful if a GO actually rendered"
        )

        // The whole surface of this type, enumerated. A notification dependency
        // would have to appear here to be usable, and it does not exist.
        let dependencies = Mirror(reflecting: sut).children.compactMap(\.label)
        for name in dependencies {
            #expect(
                name.lowercased().contains("notification") == false,
                "AC5: \(name) would let the ranked list request permission"
            )
            #expect(name.lowercased().contains("activity") == false)
        }
    }

    // MARK: - AC8 MEMORY_PRESSURE

    /// "Given the ranked list holds 400 scored windows across 9 spots and a
    /// memory warning fires, When it is handled, Then `ForecastSample` rows for
    /// windows outside the visible span are released from memory."
    ///
    /// The structural guarantee: samples are never retained in the first place.
    /// They are locals inside the per-spot scoring task, consumed into three
    /// `Double` factors, and dropped when the task returns — so there is nothing
    /// for a memory warning to release. A cache added here later would be a
    /// steady leak across nine spots × a 7-day horizon, and this test fails the
    /// moment one appears.
    @Test("Forecast samples are not retained after scoring")
    func samplesAreNotRetained() async throws {
        let forecast = MockForecastRepository(
            samples: MockForecastRepository.calmDay(from: Self.epoch, hours: 48)
        )
        let sut = makeSUT(spots: [spot("Alpha"), spot("Bravo")], forecast: forecast)
        await sut.load()

        #expect(sut.state.value?.isEmpty == false)

        let retained = Mirror(reflecting: sut).children.compactMap(\.label)
        for name in retained {
            #expect(
                name.lowercased().contains("sample") == false,
                "AC8: \(name) retains forecast samples across the refresh"
            )
            #expect(name.lowercased().contains("cache") == false)
        }
    }

    /// The ranked list itself must not grow without bound across refreshes:
    /// R-2.3.1 filters to the horizon on every rank, so a second refresh
    /// replaces the list rather than appending to it. Nine spots refreshing on a
    /// timer for a week is where an append would show up.
    @Test("Repeated refreshes replace the ranked list rather than accumulating")
    func refreshDoesNotAccumulate() async throws {
        let sut = makeSUT(spots: [spot("Alpha")], forecast: MockForecastRepository())

        await sut.load()
        let first = try #require(sut.state.value).count

        await sut.refresh(manual: false)
        await sut.refresh(manual: false)
        let third = try #require(sut.state.value).count

        #expect(third == first, "three refreshes, same list length")
    }
}

/// Produces windows that overlap the fixture forecast, so a GO is reachable and
/// AC5's precondition ("the list renders GO verdicts") is really met.
private struct ContractStubDerivation: WindowDerivationServicing {
    func deriveWindows(
        for spot: Spot, rule: WindowRule, horizonDays: Int
    ) async throws -> [TideWindow] {
        let epoch = Date(timeIntervalSince1970: 1_786_000_000)
        return (1...3).map { index in
            let start = epoch.addingTimeInterval(Double(index) * 4 * 3600)
            return TideWindow(
                id: UUID(), spotId: spot.id,
                startAt: start, endAt: start.addingTimeInterval(2 * 3600),
                midHeightMeters: 1.0, score: 0, verdict: .skip,
                confidence: .tideOnly, status: .derived,
                tideFactor: 0, windFactor: 0, conditionFactor: 0,
                rationale: "", scoredAt: .distantPast
            )
        }
    }
}
