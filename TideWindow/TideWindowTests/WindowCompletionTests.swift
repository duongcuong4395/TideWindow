//
//  WindowCompletionTests.swift
//  TideWindowTests
//
//  G7. The "How was it?" screen existed and nothing ever led to it: no window
//  was ever marked completed, and one the user armed was voided by the first
//  refresh after it ended. The store is the real one, because voiding is its
//  decision.
//

import Foundation
import SwiftData
import Testing
@testable import TideWindow

@MainActor
@Suite("After an armed window ends — E02-F02 AC9 · §9.2", .serialized)
struct WindowCompletionTests {

    private static let epoch = Date(timeIntervalSince1970: 1_786_000_000)

    private let spot = Spot(
        id: UUID(), name: "Bodega", latitude: 38.3, longitude: -123.05,
        status: .active, createdAt: epoch, updatedAt: epoch, sortIndex: 0, stationId: "9415625"
    )

    private struct Derived: WindowDerivationServicing {
        let windows: [TideWindow]
        func deriveWindows(for spot: Spot, rule: WindowRule, horizonDays: Int) async throws -> [TideWindow] {
            windows
        }
    }

    private func window(startsInHours hours: Double, score: Int = 82) -> TideWindow {
        let start = Self.epoch.addingTimeInterval(hours * 3600)
        return TideWindow(
            id: UUID(), spotId: spot.id, startAt: start, endAt: start.addingTimeInterval(7200),
            midHeightMeters: 1, score: score, verdict: .go, confidence: .full, status: .scored,
            tideFactor: 1, windFactor: 1, conditionFactor: 1, rationale: "", scoredAt: Self.epoch
        )
    }

    /// Armed, and then rescored before it began.
    private func store(arming window: TideWindow, rescoredTo score: Int = 40) async throws
        -> (SwiftDataWindowRepository, UUID)
    {
        let store = SwiftDataWindowRepository(modelContainer: try AppDatabase.makeInMemoryContainer())
        let id = try #require(try await store.upsert([window], forSpot: spot.id).first).id
        try await store.setStatus(.armed, forWindow: id)
        var rescored = window
        rescored.score = score
        try await store.upsert([rescored], forSpot: spot.id)
        return (store, id)
    }

    private func refresh(_ store: any WindowRepository, deriving windows: [TideWindow]) async -> WindowsViewModel {
        let list = WindowsViewModel(
            spotRepository: MockSpotRepository(spots: [spot]),
            ruleRepository: MockRuleRepository(rules: [spot.id: RulePresets.lastOfTheEbb()]),
            windowRepository: store, derivation: Derived(windows: windows),
            forecast: MockForecastRepository(), entitlement: MockEntitlementService(entitlement: .pro),
            stationIndex: MockStationIndex(), clock: FixedClock(at: Self.epoch)
        )
        await list.load()
        return list
    }

    private func arm(
        _ store: any WindowRepository, _ notifications: MockNotificationScheduler,
        _ activities: MockLiveActivityCoordinator
    ) -> ArmWindowViewModel {
        ArmWindowViewModel(
            windows: store, spots: MockSpotRepository(spots: [spot]), activities: activities,
            notifications: notifications, entitlement: MockEntitlementService(entitlement: .pro),
            stationIndex: MockStationIndex(),
            predictions: MockTidePredictionRepository(), forecast: MockForecastRepository(), clock: FixedClock(at: Self.epoch)
        )
    }

    private func question(_ store: any WindowRepository, _ outcomes: any OutcomeRepository, _ id: UUID) -> OutcomeViewModel {
        OutcomeViewModel(
            windowId: id, windows: store, spots: MockSpotRepository(spots: [spot]),
            stationIndex: MockStationIndex(), repository: outcomes, clock: FixedClock(at: Self.epoch)
        )
    }

    @Test("A refresh completes it, and it is asked about until there is an answer")
    func refreshCompletes() async throws {
        let (store, id) = try await store(arming: window(startsInHours: -3))
        let outcomes = MockOutcomeRepository()

        let list = await refresh(store, deriving: [window(startsInHours: 9)])

        #expect(try await store.window(id: id)?.status == .completed)
        #expect(list.state.value?.contains { $0.id == id } == false, "it is over, so it is not ranked")
        #expect(await WindowCompletion.toAskAbout(in: store, outcomes: outcomes)?.id == id)

        let question = question(store, outcomes, id)
        question.selection = .worseThanScored
        await question.submit()
        #expect(await outcomes.saved.first?.scoreAtArm == 82, "the score they went on, not the later 40")
        #expect(await WindowCompletion.toAskAbout(in: store, outcomes: outcomes) == nil)
    }

    @Test("The question says which window it means")
    func questionNamesTheWindow() async throws {
        let (store, id) = try await store(arming: window(startsInHours: -3))
        let question = question(store, MockOutcomeRepository(), id)

        await question.load()

        #expect(question.spotName == "Bodega")
        #expect(question.timeSpan?.isEmpty == false)
        #expect(question.scoreAtArm == 82)
        #expect(question.spotId == spot.id, "a worse answer opens this spot's rule")
    }

    @Test("Swiping the question away ends it for that window")
    func dismissedIsNotAskedAgain() async throws {
        let (store, id) = try await store(arming: window(startsInHours: -3))
        await WindowCompletion.completeEnded(in: store, now: Self.epoch)
        let outcomes = SwiftDataOutcomeRepository(modelContainer: try AppDatabase.makeInMemoryContainer())
        #expect(await WindowCompletion.toAskAbout(in: store, outcomes: outcomes)?.id == id)

        await question(store, outcomes, id).dismissWithoutSubmitting()

        #expect(await WindowCompletion.toAskAbout(in: store, outcomes: outcomes) == nil)
        #expect(try await outcomes.outcomes().isEmpty)
    }

    /// Launch can come before any refresh.
    @Test("Launch completes it, clears the reminder, and lets the countdown fade")
    func launchCompletes() async throws {
        let (store, id) = try await store(arming: window(startsInHours: -3))
        let activities = MockLiveActivityCoordinator(running: [id])
        let notifications = MockNotificationScheduler(authorized: true)

        await arm(store, notifications, activities).reconcileOnLaunch()

        #expect(try await store.window(id: id)?.status == .completed)
        #expect(await activities.events == [.ended(id, immediately: false)], "R-3.1.2's 15 minutes")
        #expect(await notifications.cancelCount == 1)
    }

    @Test("A window still under way, disarmed or voided is not asked about", arguments: [
        WindowStatus.armed, .scored, .voided,
    ])
    func othersAreNotAskedAbout(status: WindowStatus) async throws {
        let (store, id) = try await store(arming: window(startsInHours: status == .armed ? -1 : -3))
        try await store.setStatus(status, forWindow: id)

        await WindowCompletion.completeEnded(in: store, now: Self.epoch)

        #expect(try await store.window(id: id)?.status == status)
        #expect(await WindowCompletion.toAskAbout(in: store, outcomes: MockOutcomeRepository()) == nil)
    }

    // MARK: - The store

    /// The window as it was stored before `scoreAtArm`.
    enum Before {
        @Model
        final class PersistedTideWindow {
            @Attribute(.unique) var id: UUID
            var spotId: UUID
            var startAt: Date
            var endAt: Date
            var midHeightMeters: Double
            var score: Int
            var verdictRaw: String
            var confidenceRaw: String
            var statusRaw: String
            var tideFactor: Double
            var windFactor: Double
            var conditionFactor: Double
            var rationale: String
            var scoredAt: Date

            init(id: UUID, date: Date) {
                self.id = id
                spotId = UUID()
                startAt = date
                endAt = date
                midHeightMeters = 1
                score = 70
                verdictRaw = "go"
                confidenceRaw = "full"
                statusRaw = "armed"
                tideFactor = 1
                windFactor = 1
                conditionFactor = 1
                rationale = ""
                scoredAt = date
            }
        }
    }

    @Test("A store written before this change still opens with its windows")
    func olderStoreOpens() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "TideWindow.store")
        let id = UUID()
        do {
            let schema = Schema([Before.PersistedTideWindow.self])
            let old = try ModelContainer(
                for: schema, configurations: [ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)]
            )
            old.mainContext.insert(Before.PersistedTideWindow(id: id, date: Self.epoch))
            try old.mainContext.save()
        }

        let now = try ModelContainer(
            for: AppDatabase.schema,
            configurations: [ModelConfiguration(schema: AppDatabase.schema, url: url, cloudKitDatabase: .none)]
        )
        let window = try await SwiftDataWindowRepository(modelContainer: now).armedWindow()

        #expect(window?.id == id)
        #expect(window?.score == 70)
        #expect(window?.scoreAtArm == nil)
    }
}
