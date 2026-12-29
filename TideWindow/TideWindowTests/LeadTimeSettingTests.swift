//
//  LeadTimeSettingTests.swift
//  TideWindowTests
//
//  G2. "Notify me before" was saved and shown, and every reminder still came 60
//  minutes ahead. These go through `AppDependencies`, because the missing piece
//  was the wire between the setting and the arm flow, not either end of it.
//

import Foundation
import Testing
@testable import TideWindow

@Suite("Lead time setting — R-3.1.1")
@MainActor
struct LeadTimeSettingTests {

    private static let now = Date(timeIntervalSince1970: 1_786_000_000)

    private let spot = Spot(
        id: UUID(), name: "Bodega Head", latitude: 38.3, longitude: -123.05, status: .active,
        createdAt: now, updatedAt: now, sortIndex: 0, stationId: "9414290"
    )

    private func window(startsInMinutes: Double, status: WindowStatus = .scored) -> TideWindow {
        let start = Self.now.addingTimeInterval(startsInMinutes * 60)
        return TideWindow(
            id: UUID(), spotId: spot.id, startAt: start, endAt: start.addingTimeInterval(7200),
            midHeightMeters: 1, score: 82, verdict: .go, confidence: .full,
            status: status, tideFactor: 1, windFactor: 1, conditionFactor: 1,
            rationale: "", scoredAt: Self.now
        )
    }

    private func makeApp(
        _ window: TideWindow, _ notifications: MockNotificationScheduler
    ) -> AppDependencies {
        let defaults = UserDefaults(suiteName: "TideWindowTests.\(UUID().uuidString)")!
        return AppDependencies(
            clock: FixedClock(at: Self.now),
            stationIndex: MockStationIndex(),
            spotRepository: MockSpotRepository(spots: [spot]),
            ruleRepository: MockRuleRepository(),
            tidePredictions: MockTidePredictionRepository(),
            forecast: MockForecastRepository(),
            outcomes: MockOutcomeRepository(),
            windows: MockWindowRepository(windows: [window]),
            accessPoints: MockAccessPointRepository(),
            liveActivities: MockLiveActivityCoordinator(),
            notifications: notifications,
            entitlement: MockEntitlementService(entitlement: .pro),
            purchases: MockPurchaseService(),
            settings: UserSettingsStore(defaults: defaults)
        )
    }

    /// Minutes between the pending reminder and the window, or nil without one.
    private func lead(_ notifications: MockNotificationScheduler, _ window: TideWindow) async -> Double? {
        await notifications.scheduled.first.map { window.startAt.timeIntervalSince($0.fireAt) / 60 }
    }

    /// Waits for the setting to take effect, for at most three seconds.
    private func settles(
        _ notifications: MockNotificationScheduler, _ window: TideWindow, at expected: Double
    ) async throws -> Double? {
        for _ in 0..<60 {
            if await lead(notifications, window) == expected { break }
            try await Task.sleep(for: .milliseconds(50))
        }
        return await lead(notifications, window)
    }

    @Test("Arming uses the chosen lead time, even one chosen after the screen opened")
    func armingUsesTheSetting() async throws {
        let window = window(startsInMinutes: 300)
        let notifications = MockNotificationScheduler(authorized: true)
        let app = makeApp(window, notifications)
        let screen = app.makeArmWindowViewModel()

        app.settings.armLeadMinutes = 30
        await screen.arm(windowId: window.id)

        #expect(await lead(notifications, window) == 30)
        #expect(screen.leadMinutes == 30, "the permission sheet promises this number")
        #expect(await notifications.scheduled.first?.notification.title.contains("30") == true)
    }

    @Test("Changing the lead time moves the reminder of a window already armed")
    func armedWindowFollowsTheSetting() async throws {
        let window = window(startsInMinutes: 300)
        let notifications = MockNotificationScheduler(authorized: true)
        let app = makeApp(window, notifications)
        await app.makeArmWindowViewModel().arm(windowId: window.id)
        #expect(await lead(notifications, window) == 60)

        for minutes in [65, 70, 75, 90] { app.settings.armLeadMinutes = minutes }

        #expect(try await settles(notifications, window, at: 90) == 90)
        #expect(await notifications.pendingRequestCount() == 1)
    }

    /// 45 minutes away, a 60-minute reminder is already in the past.
    @Test("A lead time that has already passed leaves the old reminder alone")
    func passedLeadKeepsTheReminder() async throws {
        let window = window(startsInMinutes: 45)
        let notifications = MockNotificationScheduler(authorized: true)
        let app = makeApp(window, notifications)
        app.settings.armLeadMinutes = 30
        let screen = app.makeArmWindowViewModel()
        await screen.arm(windowId: window.id)

        app.settings.armLeadMinutes = 60
        await screen.rescheduleReminder()

        #expect(await lead(notifications, window) == 30)
    }

    @Test("With nothing armed, or no permission, no reminder is made")
    func nothingToMove() async throws {
        let scored = window(startsInMinutes: 300)
        let allowed = MockNotificationScheduler(authorized: true)
        await makeApp(scored, allowed).makeArmWindowViewModel().rescheduleReminder()
        #expect(await allowed.pendingRequestCount() == 0)

        let armed = window(startsInMinutes: 300, status: .armed)
        let denied = MockNotificationScheduler(authorized: false)
        await makeApp(armed, denied).makeArmWindowViewModel().rescheduleReminder()
        #expect(await denied.pendingRequestCount() == 0)
    }
}
