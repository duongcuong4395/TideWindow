//
//  TideOutageTests.swift
//  TideWindowTests
//
//  ERR-TID-001 and ERR-NET-001 on the Windows list: NOAA not answering is not
//  the same as having no spots, and what was saved stays visible.
//

import Foundation
import Testing
@testable import TideWindow

@MainActor
@Suite("The tide service is down — E02-F01 AC6")
struct TideOutageTests {

    private static let epoch = Date(timeIntervalSince1970: 1_786_000_000)
    private let clock = MutableClock(epoch)
    private let store = MockWindowRepository()

    private func spot(_ name: String, updatedAt: Date = epoch, stationId: String = "9414290") -> Spot {
        Spot(
            id: UUID(), name: name, latitude: 37.8199, longitude: -122.4783,
            status: .active, createdAt: Self.epoch, updatedAt: updatedAt,
            sortIndex: 0, stationId: stationId
        )
    }

    private func makeSUT(
        _ spots: [Spot], failing: [String: any Error] = [:], budget: TimeInterval = 6
    ) -> WindowsViewModel {
        WindowsViewModel(
            spotRepository: MockSpotRepository(spots: spots),
            ruleRepository: MockRuleRepository(
                rules: Dictionary(uniqueKeysWithValues: spots.map { ($0.id, RulePresets.lastOfTheEbb()) })
            ),
            windowRepository: store,
            derivation: Derivation(failing: failing),
            forecast: MockForecastRepository(
                samples: MockForecastRepository.calmDay(from: Self.epoch, hours: 48)
            ),
            entitlement: MockEntitlementService(entitlement: .pro),
            stationIndex: MockStationIndex(),
            clock: clock, fanOutBudget: budget
        )
    }

    private let noaaDown = AppError.predictionsUnavailable(stationId: "9414290")

    @Test("Nothing saved: the screen says what failed, not that there are no spots")
    func outageWithNothingSaved() async {
        let sut = makeSUT([spot("Alpha")], failing: ["Alpha": noaaDown])
        await sut.load()
        #expect(sut.state == .error(noaaDown))
    }

    @Test("Saved windows stay on screen, marked stale")
    func outageKeepsSavedWindows() async throws {
        let alpha = spot("Alpha")
        await makeSUT([alpha]).load()
        let saved = try await store.windows(forSpot: alpha.id)
        try #require(saved.count == 3 && saved.allSatisfy { $0.confidence == .full })

        clock.advance(by: 3600)
        let sut = makeSUT([alpha], failing: ["Alpha": noaaDown])
        await sut.load()

        let shown = try #require(sut.state.value).map(\.window)
        #expect(Set(shown.map(\.id)) == Set(saved.map(\.id)))
        #expect(shown.allSatisfy { $0.confidence == .stale })
        #expect(sut.tideBanner == noaaDown)
        #expect(try await store.windows(forSpot: alpha.id) == saved, "only the display is marked")
    }

    /// R-2.5.2: past 12 hours the wind in a saved score is no basis for a Go.
    @Test("A saved Go is not shown as Go after twelve hours")
    func oldGoIsCapped() async throws {
        let alpha = spot("Alpha")
        await makeSUT([alpha]).load()
        try #require(try await store.windows(forSpot: alpha.id).contains { $0.verdict == .go })

        clock.advance(by: 13 * 3600)
        let sut = makeSUT([alpha], failing: ["Alpha": noaaDown])
        await sut.load()

        let shown = try #require(sut.state.value).map(\.window)
        #expect(shown.allSatisfy { $0.confidence == .veryStale && $0.verdict != .go })
    }

    @Test("One spot's outage leaves the other spot's windows alone")
    func outageOfOneSpot() async throws {
        let sut = makeSUT([spot("Alpha"), spot("Bravo")], failing: ["Alpha": noaaDown])
        await sut.load()
        let shown = try #require(sut.state.value)
        #expect(shown.count == 3 && shown.allSatisfy { $0.spotName == "Bravo" })
        #expect(sut.tideBanner == noaaDown, "the list says why Alpha is missing")
    }

    /// The saved windows came from the old station's tides.
    @Test("After a station change, windows from the old station are not shown")
    func stationChangeDropsSavedWindows() async {
        let alpha = spot("Alpha")
        await makeSUT([alpha]).load()

        clock.advance(by: 60)
        var moved = alpha
        moved.stationId = "9415625"
        moved.updatedAt = clock.now
        let sut = makeSUT([moved], failing: ["Alpha": noaaDown])
        await sut.load()
        #expect(sut.state == .error(noaaDown))
    }

    @Test("Tides that miss the deadline are an error, not an empty screen")
    func deadlineBeforeTheTides() async {
        let sut = makeSUT([spot("Alpha")], failing: ["Alpha": Stall()], budget: 0.2)
        await sut.load()
        #expect(sut.state == .error(.requestTimedOut(service: "NOAA CO-OPS")))
    }

    @Test("A spot with no windows at all is not told to add a spot")
    func noWindowsStillOffersTheRule() async {
        let alpha = spot("Alpha", stationId: "none")
        let sut = makeSUT([alpha])
        await sut.load()
        #expect(sut.state == .empty)
        #expect(sut.nearestMissSpotId == alpha.id)
    }
}

/// Never answers; ends only when cancelled.
private struct Stall: Error {}

/// Three calm windows per spot, unless its name is in `failing`.
private struct Derivation: WindowDerivationServicing {
    let failing: [String: any Error]

    func deriveWindows(
        for spot: Spot, rule: WindowRule, horizonDays: Int
    ) async throws -> [TideWindow] {
        if let error = failing[spot.name] {
            if error is Stall { try await Task.sleep(for: .seconds(60)) }
            throw error
        }
        guard spot.stationId != "none" else { return [] }
        let epoch = Date(timeIntervalSince1970: 1_786_000_000)
        return (3...5).map { index in
            let start = epoch.addingTimeInterval(Double(index) * 6 * 3600)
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
