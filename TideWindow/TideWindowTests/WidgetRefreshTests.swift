//
//  WidgetRefreshTests.swift
//  TideWindowTests
//
//  G9. Nothing in the app ever told the widget to read again, so an archived
//  spot or a new rule could stay on the Home Screen for up to a day (§17.7).
//

import Foundation
import SwiftData
import Testing
@testable import TideWindow

@MainActor
@Suite("The widget follows the app — §17.7", .serialized)
struct WidgetRefreshTests {

    private static let epoch = Date(timeIntervalSince1970: 1_786_000_000)

    private final class Counter {
        var count = 0
    }

    private let spots = FixtureData.spots(from: epoch)

    /// The app as it is put together, with a counter in place of WidgetKit.
    private func app(_ counter: Counter) -> AppDependencies {
        AppDependencies(
            clock: FixedClock(at: Self.epoch), stationIndex: MockStationIndex(),
            spotRepository: MockSpotRepository(spots: spots),
            ruleRepository: MockRuleRepository(rules: FixtureData.rules(for: spots)),
            tidePredictions: MockTidePredictionRepository(
                extremes: MockTidePredictionRepository.oneDay(from: Self.epoch)
            ),
            forecast: MockForecastRepository(), outcomes: MockOutcomeRepository(),
            windows: MockWindowRepository(windows: FixtureData.windows(for: spots, from: Self.epoch)),
            accessPoints: MockAccessPointRepository(), liveActivities: MockLiveActivityCoordinator(),
            notifications: MockNotificationScheduler(authorized: true),
            entitlement: MockEntitlementService(entitlement: .pro), purchases: MockPurchaseService(),
            reloadWidget: { counter.count += 1 }
        )
    }

    // MARK: - Being told

    @Test("Every kind of change reaches it")
    func everyChange() {
        let counter = Counter()
        let data = app(counter).data

        data.spotsDidChange()
        data.rulesDidChange()
        data.windowsDidChange()
        data.scoresWereSaved()

        #expect(counter.count == 4)
    }

    @Test("Archiving a spot reaches it")
    func archiving() async throws {
        let counter = Counter()
        let list = app(counter).makeSpotsViewModel()
        await list.load()
        #expect(counter.count == 0, "reading changes nothing")

        await list.archive(try #require(list.state.value?.first))

        #expect(counter.count > 0)
    }

    @Test("New scores reach it once they are saved")
    func newScores() async {
        let counter = Counter()

        await app(counter).makeWindowsViewModel().load()

        #expect(counter.count == 1)
    }

    @Test("Arming and disarming reach it")
    func arming() async throws {
        let counter = Counter()
        let app = app(counter)
        let window = try #require(
            FixtureData.windows(for: spots, from: Self.epoch).first { $0.status == .scored && $0.startAt > Self.epoch }
        )
        let arm = app.makeArmWindowViewModel()

        await arm.arm(windowId: window.id)
        if case .replaceArmed(_, let incoming) = arm.prompt { await arm.confirmReplace(incoming: incoming) }
        let armed = counter.count
        #expect(armed > 0)

        await arm.disarm(window)
        #expect(counter.count > armed)
    }

    // MARK: - What it reads

    private func window(for spot: Spot, scoredAt: Date) -> TideWindow {
        TideWindow(
            id: UUID(), spotId: spot.id, startAt: Self.epoch.addingTimeInterval(3600),
            endAt: Self.epoch.addingTimeInterval(10_800), midHeightMeters: 1, score: 82, verdict: .go,
            confidence: .full, status: .scored, tideFactor: 1, windFactor: 1, conditionFactor: 1,
            rationale: "", scoredAt: scoredAt
        )
    }

    /// Through the app's own repositories: the widget reads what they wrote.
    private func read(_ spot: Spot, windowScoredAt scoredAt: Date) async throws
        -> (windows: [RankedWindow], hasSpots: Bool)
    {
        let container = try AppDatabase.makeInMemoryContainer()
        try await SwiftDataSpotRepository(modelContainer: container).save(spot, station: nil)
        try await SwiftDataWindowRepository(modelContainer: container)
            .upsert([window(for: spot, scoredAt: scoredAt)], forSpot: spot.id)
        return try SharedStoreWindowSource.read(ModelContext(container))
    }

    @Test("It shows a window scored since the spot was last edited")
    func showsCurrentWindows() async throws {
        let loaded = try await read(spots[0], windowScoredAt: Self.epoch)
        #expect(loaded.windows.map(\.spotName) == [spots[0].name])
    }

    /// The app can be closed between the two.
    @Test("After a station change it does not show the old station's times")
    func leavesOutTheOldStation() async throws {
        var spot = spots[0]
        spot.updatedAt = Self.epoch.addingTimeInterval(60)

        let loaded = try await read(spot, windowScoredAt: Self.epoch)

        #expect(loaded.windows.isEmpty)
        #expect(loaded.hasSpots, "not \"add a spot\": there is one")
    }

    @Test("It does not show an archived spot")
    func leavesOutArchived() async throws {
        var spot = spots[0]
        spot.status = .archived

        let loaded = try await read(spot, windowScoredAt: Self.epoch)

        #expect(loaded.windows.isEmpty)
        #expect(loaded.hasSpots == false)
    }
}
