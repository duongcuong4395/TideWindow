//
//  SavedListFirstTests.swift
//  TideWindowTests
//
//  §20.1: the ranked list is on screen from what was saved, before any request
//  has been answered.
//

import Foundation
import SwiftData
import Testing
@testable import TideWindow

@MainActor
@Suite("The saved list comes first — cold launch budget")
struct SavedListFirstTests {

    private static let epoch = Date(timeIntervalSince1970: 1_786_000_000)
    private let clock = MutableClock(epoch)
    private let store = MockWindowRepository()
    private let forecast = MockForecastRepository(
        samples: MockForecastRepository.calmDay(from: epoch, hours: 72)
    )
    private let spot = Spot(
        id: UUID(), name: "Alpha", latitude: 37.8199, longitude: -122.4783,
        status: .active, createdAt: epoch, updatedAt: epoch, sortIndex: 0, stationId: "9414290"
    )

    /// A new view model each time, like a new launch. Only the stores are shared.
    private func launch() -> WindowsViewModel {
        WindowsViewModel(
            spotRepository: MockSpotRepository(spots: [spot]),
            ruleRepository: MockRuleRepository(rules: [spot.id: RulePresets.lastOfTheEbb()]),
            windowRepository: store,
            derivation: TwoWindows(),
            forecast: forecast,
            entitlement: MockEntitlementService(entitlement: .pro),
            stationIndex: MockStationIndex(),
            clock: clock
        )
    }

    /// The list as it stands while the wind has not arrived.
    private func whileWaiting(_ check: (WindowsViewModel) throws -> Void) async throws {
        await forecast.setDelay(60)
        let sut = launch()
        let loading = Task { await sut.load() }
        let calls = await forecast.samplesCallCount
        while await forecast.samplesCallCount == calls { try await Task.sleep(for: .milliseconds(1)) }
        try check(sut)
        await forecast.setDelay(0)
        loading.cancel()
    }

    @Test("Saved windows are listed while the wind is still on its way")
    func savedWindowsFirst() async throws {
        await launch().load()
        let saved = try await store.windows(forSpot: spot.id)
        try #require(saved.contains { $0.verdict == .go })

        try await whileWaiting { sut in
            let shown = try #require(sut.state.value).map(\.window)
            #expect(Set(shown.map(\.id)) == Set(saved.map(\.id)))
            #expect(shown.allSatisfy { $0.confidence == .full }, "saved a moment ago is not stale")
            #expect(sut.isRefreshing)
        }
    }

    /// R-2.5.2. A Go from yesterday must not greet the user, even for a second.
    @Test("An old saved Go is not shown as Go", arguments: [
        (4.0, WindowConfidence.stale, true), (13.0, .veryStale, false),
    ])
    func ageApplies(hours: Double, expected: WindowConfidence, mayBeGo: Bool) async throws {
        await launch().load()
        clock.advance(by: hours * 3600)
        try await whileWaiting { sut in
            let shown = try #require(sut.state.value).map(\.window)
            #expect(shown.isEmpty == false)
            #expect(shown.allSatisfy { $0.confidence == expected })
            #expect(shown.contains { $0.verdict == .go } == mayBeGo)
        }
    }

    @Test("With nothing saved the screen is loading, not empty")
    func firstLaunchStillLoads() async throws {
        try await whileWaiting { sut in #expect(sut.state == .loading) }
    }

    /// SwiftData's own executor does: a refresh then holds up the very list it
    /// is refreshing.
    @Test("A store called from the main thread does not work on it")
    func storesLeaveTheMainThread() async throws {
        let container = try AppDatabase.makeInMemoryContainer()
        try #require(pthread_main_np() != 0)
        let store = SwiftDataWindowRepository(modelContainer: container)
        #expect(await store.isOnMainThread == false)
    }
}

private extension SwiftDataWindowRepository {
    var isOnMainThread: Bool { pthread_main_np() != 0 }
}

/// Two calm windows, 20 and 26 hours out.
private struct TwoWindows: WindowDerivationServicing {
    func deriveWindows(for spot: Spot, rule: WindowRule, horizonDays: Int) async throws -> [TideWindow] {
        let epoch = Date(timeIntervalSince1970: 1_786_000_000)
        return [20.0, 26].map { hours in
            let start = epoch.addingTimeInterval(hours * 3600)
            return TideWindow(
                id: UUID(), spotId: spot.id, startAt: start, endAt: start.addingTimeInterval(7200),
                midHeightMeters: 0.2, score: 0, verdict: .skip, confidence: .tideOnly, status: .derived,
                tideFactor: 0, windFactor: 0, conditionFactor: 0, rationale: "", scoredAt: epoch
            )
        }
    }
}
