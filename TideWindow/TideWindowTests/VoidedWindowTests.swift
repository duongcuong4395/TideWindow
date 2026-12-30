//
//  VoidedWindowTests.swift
//  TideWindowTests
//
//  G10 and half of G3. What happens to a window the user armed when a refresh
//  no longer makes it. The store is the real one: voiding is its decision, and
//  the mock does not take it.
//

import Foundation
import Testing
@testable import TideWindow

@MainActor
@Suite("An armed window the refresh no longer makes — ERR-DAT-001", .serialized)
struct VoidedWindowTests {

    private static let epoch = Date(timeIntervalSince1970: 1_786_000_000)

    private let spot = Spot(
        id: UUID(), name: "Bodega", latitude: 38.3, longitude: -123.05,
        status: .active, createdAt: epoch, updatedAt: epoch,
        sortIndex: 0, stationId: "9415625"
    )

    private struct Derived: WindowDerivationServicing {
        let windows: [TideWindow]
        func deriveWindows(for spot: Spot, rule: WindowRule, horizonDays: Int) async throws -> [TideWindow] {
            windows
        }
    }

    private func window(startsInHours hours: Double) -> TideWindow {
        let start = Self.epoch.addingTimeInterval(hours * 3600)
        return TideWindow(
            id: UUID(), spotId: spot.id, startAt: start, endAt: start.addingTimeInterval(7200),
            midHeightMeters: 1, score: 82, verdict: .go, confidence: .full, status: .scored,
            tideFactor: 1, windFactor: 1, conditionFactor: 1, rationale: "", scoredAt: Self.epoch
        )
    }

    /// A store holding one armed window.
    private func store(arming window: TideWindow) async throws -> (SwiftDataWindowRepository, UUID) {
        let store = SwiftDataWindowRepository(modelContainer: try AppDatabase.makeInMemoryContainer())
        let id = try #require(try await store.upsert([window], forSpot: spot.id).first).id
        try await store.setStatus(.armed, forWindow: id)
        return (store, id)
    }

    private func list(
        _ store: any WindowRepository, deriving windows: [TideWindow], spots: [Spot]? = nil
    ) -> WindowsViewModel {
        WindowsViewModel(
            spotRepository: MockSpotRepository(spots: spots ?? [spot]),
            ruleRepository: MockRuleRepository(rules: [spot.id: RulePresets.lastOfTheEbb()]),
            windowRepository: store, derivation: Derived(windows: windows),
            forecast: MockForecastRepository(), entitlement: MockEntitlementService(entitlement: .pro),
            stationIndex: MockStationIndex(), clock: FixedClock(at: Self.epoch)
        )
    }

    private func arm(
        _ store: any WindowRepository, _ notifications: MockNotificationScheduler,
        _ activities: MockLiveActivityCoordinator = MockLiveActivityCoordinator()
    ) -> ArmWindowViewModel {
        ArmWindowViewModel(
            windows: store, spots: MockSpotRepository(spots: [spot]), activities: activities,
            notifications: notifications, entitlement: MockEntitlementService(entitlement: .pro),
            stationIndex: MockStationIndex(),
            predictions: MockTidePredictionRepository(), forecast: MockForecastRepository(), clock: FixedClock(at: Self.epoch)
        )
    }

    private func pendingReminder(for window: TideWindow) async throws -> MockNotificationScheduler {
        let notifications = MockNotificationScheduler(authorized: true)
        let fireAt = window.startAt.addingTimeInterval(-3600)
        try await notifications.scheduleLeadOnly(
            LeadNotificationContent.make(spotName: spot.name, spotId: spot.id, window: window, fireAt: fireAt),
            fireAt: fireAt
        )
        return notifications
    }

    // MARK: - The reminder

    @Test("With nothing armed, no reminder is left to fire")
    func reminderGoesWithTheWindow() async throws {
        let armed = window(startsInHours: 6)
        let (store, id) = try await store(arming: armed)
        let notifications = try await pendingReminder(for: armed)
        try await store.setStatus(.voided, forWindow: id)

        await arm(store, notifications).reconcileOnLaunch()

        #expect(await notifications.pendingRequestCount() == 0)
    }

    @Test("The reminder for a window that is still armed stays")
    func reminderStaysWhileArmed() async throws {
        let armed = window(startsInHours: 6)
        let (store, _) = try await store(arming: armed)
        let notifications = try await pendingReminder(for: armed)

        await arm(store, notifications).reconcileOnLaunch()

        #expect(await notifications.pendingRequestCount() == 1)
    }

    /// "Could not read the store" is not "nothing is armed".
    @Test("A store that cannot be read costs the user nothing")
    func unreadableStoreCancelsNothing() async throws {
        let armed = window(startsInHours: 6)
        let store = MockWindowRepository(windows: [armed])
        await store.setError(.dataInvalidated(reason: "store"))
        let notifications = try await pendingReminder(for: armed)
        let activities = MockLiveActivityCoordinator(running: [armed.id])

        await arm(store, notifications, activities).reconcileOnLaunch()

        #expect(await notifications.pendingRequestCount() == 1)
        #expect(await activities.ended.isEmpty)
    }

    // MARK: - The refresh

    @Test("The list says that the armed window is gone, until told otherwise")
    func listReportsTheVoidedWindow() async throws {
        let (store, id) = try await store(arming: window(startsInHours: 6))
        let list = list(store, deriving: [window(startsInHours: 9)])

        await list.load()

        #expect(try await store.window(id: id)?.status == .voided)
        #expect(list.armedWindowWasVoided)
        await list.refresh(manual: false)
        #expect(list.armedWindowWasVoided, "a later refresh does not hide it")
        list.dismissVoidedNotice()
        #expect(list.armedWindowWasVoided == false)
    }

    @Test("A rule that makes no windows at all voids the armed one too")
    func ruleWithoutWindowsVoids() async throws {
        let (store, id) = try await store(arming: window(startsInHours: 6))
        let list = list(store, deriving: [])

        await list.load()

        #expect(try await store.window(id: id)?.status == .voided)
        #expect(list.armedWindowWasVoided)
        #expect(list.state == .empty)
    }

    /// An archived spot is not refreshed, so nothing would ever void its window:
    /// it would go on reminding, and stand in the way of arming another.
    @Test("Archiving a spot disarms its window", arguments: [false, true])
    func archivingDisarms(anotherSpotIsLeft: Bool) async throws {
        let (store, id) = try await store(arming: window(startsInHours: 6))
        var archived = spot
        archived.status = .archived
        let other = Spot(
            id: UUID(), name: "Drakes", latitude: 38, longitude: -123, status: .active,
            createdAt: Self.epoch, updatedAt: Self.epoch, sortIndex: 1, stationId: "9415020"
        )
        let list = list(
            store, deriving: [window(startsInHours: 9)],
            spots: anotherSpotIsLeft ? [archived, other] : [archived]
        )
        var saves = 0
        list.onScoresSaved = { saves += 1 }

        await list.load()

        #expect(try await store.armedWindow() == nil)
        #expect(try await store.window(id: id)?.status == .scored, "disarmed, as if by hand")
        #expect(saves == 1, "the reminder is cancelled on this signal")
        #expect(list.armedWindowWasVoided == false, "the user did this themselves")
    }

    /// The derivation only makes windows that have not begun, so every refresh
    /// after the start used to void the one the user was standing in.
    @Test("An armed window that has begun stays armed and on top")
    func windowUnderWayIsKept() async throws {
        let (store, id) = try await store(arming: window(startsInHours: -1))
        let list = list(store, deriving: [window(startsInHours: 9)])

        await list.load()

        #expect(try await store.window(id: id)?.status == .armed)
        #expect(list.state.value?.first?.window.id == id)
        #expect(list.armedWindowWasVoided == false)
    }

    @Test("An armed window that is over makes way without an alarm")
    func finishedWindowIsQuiet() async throws {
        let (store, _) = try await store(arming: window(startsInHours: -3))
        let list = list(store, deriving: [window(startsInHours: 9)])

        await list.load()

        #expect(try await store.armedWindow() == nil, "another window can be armed")
        #expect(list.armedWindowWasVoided == false, "nothing changed under the user, it just ended")
    }
}
