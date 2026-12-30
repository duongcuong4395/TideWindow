//
//  LiveActivityStartTests.swift
//  TideWindowTests
//
//  G17. The Live Activity started the moment a window was armed, even days
//  ahead. The system ends one after eight hours, so it was gone before the
//  window opened, and nothing brought it back.
//

import Foundation
import Testing
@testable import TideWindow

@MainActor
@Suite("When the Live Activity starts — R-3.1.1 · R-3.1.2")
struct LiveActivityStartTests {

    nonisolated private static let epoch = Date(timeIntervalSince1970: 1_786_000_000)
    nonisolated private static func hour(_ value: Double) -> Date { epoch.addingTimeInterval(value * 3600) }

    private let spot = Spot(
        id: UUID(), name: "Bodega Head", latitude: 38.3, longitude: -123.05,
        status: .active, createdAt: epoch, updatedAt: epoch, sortIndex: 0, stationId: "9414290"
    )
    private let forecast = MockForecastRepository()

    /// Three hours long.
    private func window(opensInHours: Double) -> TideWindow {
        TideWindow(
            id: UUID(), spotId: spot.id, startAt: Self.hour(opensInHours), endAt: Self.hour(opensInHours + 3),
            midHeightMeters: 1, score: 82, verdict: .go, confidence: .full, status: .scored,
            tideFactor: 1, windFactor: 1, conditionFactor: 1, rationale: "Falling tide", scoredAt: Self.epoch
        )
    }

    private func app(
        _ windows: MockWindowRepository, _ activities: MockLiveActivityCoordinator,
        atHour hour: Double = 0, lead: Int = 60, entitlement: Entitlement = .pro
    ) -> ArmWindowViewModel {
        ArmWindowViewModel(
            windows: windows, spots: MockSpotRepository(spots: [spot]), activities: activities,
            notifications: MockNotificationScheduler(authorized: true),
            entitlement: MockEntitlementService(entitlement: entitlement), stationIndex: MockStationIndex(),
            predictions: MockTidePredictionRepository(), forecast: forecast,
            clock: FixedClock(at: Self.hour(hour)), armLeadMinutes: { lead }
        )
    }

    // MARK: - The rule

    @Test("It starts at once only when it can last to the end", arguments: [
        (4.0, ArmWindowUseCase.ActivityStart.now), (5.0, .now),
        (5.5, .scheduled(hour(4.5))), (48.0, .scheduled(hour(47))),
    ])
    func rule(opensInHours: Double, expected: ArmWindowUseCase.ActivityStart) {
        let activity = ArmWindowUseCase.activityWindow(
            for: window(opensInHours: opensInHours), armLeadMinutes: 60, now: Self.epoch
        )
        #expect(ArmWindowUseCase.activityStart(activity, now: Self.epoch, canSchedule: true) == expected)
    }

    @Test("Whatever starts lasts at most eight hours", arguments: [0, 60, 180, 240])
    func neverLongerThanTheSystemAllows(lead: Int) {
        for opensInHours in stride(from: 0.0, through: 72, by: 0.5) {
            let window = window(opensInHours: opensInHours)
            let activity = ArmWindowUseCase.activityWindow(for: window, armLeadMinutes: lead, now: Self.epoch)
            let start = switch ArmWindowUseCase.activityStart(activity, now: Self.epoch, canSchedule: true) {
            case .now: Self.epoch
            case .scheduled(let date), .whenOpened(let date): date
            }
            #expect(start >= Self.epoch)
            #expect(window.endAt.timeIntervalSince(start) <= 8 * 3600)
        }
    }

    @Test("The system redraws it at the opening, then R-3.1.1's 15 minutes past the end")
    func staleDate() {
        let open = Self.hour(3), end = Self.hour(6)
        #expect(ArmWindowUseCase.staleDate(opensAt: open, end: end, now: Self.epoch) == open)
        #expect(ArmWindowUseCase.staleDate(opensAt: open, end: end, now: open) == end.addingTimeInterval(900))
    }

    // MARK: - iOS 26

    @Test("Armed two days ahead, it waits, says so, and carries the reminder's own words")
    func scheduledDaysAhead() async throws {
        let w = window(opensInHours: 48), activities = MockLiveActivityCoordinator()
        let sut = app(MockWindowRepository(windows: [w]), activities)

        await sut.arm(windowId: w.id)

        let later = try #require(await activities.scheduled[w.id])
        #expect(later.at == Self.hour(47))
        #expect(later.alert.title.contains("Bodega Head") && later.alert.title.contains("60"))
        #expect(sut.scheduledLeadMinutes == 60)
        #expect(sut.liveActivityNotice == nil && sut.activityWaitsUntil == nil)
        #expect(sut.isCountdownShowing == false, "nothing is on the Lock Screen yet")
    }

    @Test("Opening the app brings a waiting one the new forecast, at the same start time")
    func waitingOneIsRefreshed() async throws {
        let w = window(opensInHours: 20), windows = MockWindowRepository(windows: [w])
        let activities = MockLiveActivityCoordinator()
        await forecast.setSamples([])
        await app(windows, activities).arm(windowId: w.id)
        #expect(await activities.conditions(windowId: w.id)?.wind == nil)

        await forecast.setSamples(MockForecastRepository.calmDay(from: Self.epoch))
        await app(windows, activities, atHour: 2).reconcileOnLaunch()

        let wind = try #require(await activities.conditions(windowId: w.id)?.wind)
        #expect(wind.knots == 9)
        #expect(wind.isStale, "nineteen hours old by the time it is first seen")
        #expect(await activities.scheduled[w.id]?.at == Self.hour(19))
        #expect(await activities.running == [w.id])
    }

    @Test("A new lead time moves one that is waiting")
    func leadTimeMovesIt() async throws {
        let w = window(opensInHours: 48), windows = MockWindowRepository(windows: [w])
        let activities = MockLiveActivityCoordinator()
        await app(windows, activities).arm(windowId: w.id)

        await app(windows, activities, lead: 120).leadTimeChanged()

        #expect(await activities.scheduled[w.id]?.at == Self.hour(46))
        #expect(await activities.running == [w.id])
    }

    @Test("A new lead time leaves one that has started alone")
    func leadTimeLeavesAStartedOne() async throws {
        let w = window(opensInHours: 3), windows = MockWindowRepository(windows: [w])
        let activities = MockLiveActivityCoordinator()
        await app(windows, activities).arm(windowId: w.id)

        await app(windows, activities, lead: 120).leadTimeChanged()

        #expect(await activities.started.count == 1)
    }

    @Test("Opened close enough to the window, a waiting one starts")
    func waitingOneStartsWhenItCanLast() async throws {
        let w = window(opensInHours: 20), windows = MockWindowRepository(windows: [w])
        let activities = MockLiveActivityCoordinator()
        await app(windows, activities).arm(windowId: w.id)

        await app(windows, activities, atHour: 16).reconcileOnLaunch()

        #expect(await activities.scheduled.isEmpty)
        #expect(await activities.running == [w.id])
    }

    @Test("The caption follows it, also when the user comes back later")
    func captionIsTrue() async throws {
        let w = window(opensInHours: 20), windows = MockWindowRepository(windows: [w])
        let activities = MockLiveActivityCoordinator()
        await app(windows, activities).arm(windowId: w.id)

        let early = app(windows, activities, atHour: 1)
        await early.reconcileOnLaunch()
        #expect(early.isCountdownShowing == false && early.scheduledLeadMinutes == 60)

        let close = app(windows, activities, atHour: 16)
        await close.reconcileOnLaunch()
        #expect(close.isCountdownShowing && close.scheduledLeadMinutes == nil)

        await activities.swipeAway(w.id)
        await close.reconcileOnLaunch()
        #expect(close.isCountdownShowing == false)
    }

    @Test("Disarming takes a waiting one with it, and its footnote")
    func disarmCancelsIt() async throws {
        let w = window(opensInHours: 48), activities = MockLiveActivityCoordinator()
        let sut = app(MockWindowRepository(windows: [w]), activities)
        await sut.arm(windowId: w.id)

        await sut.disarm(w)

        #expect(await activities.running.isEmpty)
        #expect(sut.scheduledLeadMinutes == nil)
    }

    // MARK: - Before iOS 26

    @Test("Where it cannot be scheduled, it starts the next time the app is opened in time")
    func startsWhenOpened() async throws {
        let w = window(opensInHours: 14), windows = MockWindowRepository(windows: [w])
        let activities = MockLiveActivityCoordinator(canSchedule: false)
        let sut = app(windows, activities)
        await sut.arm(windowId: w.id)
        #expect(await activities.started.isEmpty)
        #expect(sut.activityWaitsUntil == Self.hour(9), "eight hours before the end")
        #expect(sut.liveActivityNotice == nil)

        await app(windows, activities, atHour: 8).reconcileOnLaunch()
        #expect(await activities.started.isEmpty, "still too early")

        // The reminder's own time: tapping it opens the app.
        let back = app(windows, activities, atHour: 13)
        await back.reconcileOnLaunch()
        #expect(back.isCountdownShowing && back.activityWaitsUntil == nil)
        #expect(await activities.running == [w.id])
        #expect(await activities.conditions(windowId: w.id)?.heightAtOpenMeters != nil)
    }

    // MARK: - Not where it is not wanted

    @Test("One the user swiped away does not come back")
    func swipedAwayStaysAway() async throws {
        let w = window(opensInHours: 3), windows = MockWindowRepository(windows: [w])
        let activities = MockLiveActivityCoordinator()
        await app(windows, activities).arm(windowId: w.id)
        await activities.swipeAway(w.id)

        await app(windows, activities, atHour: 1).reconcileOnLaunch()

        #expect(await activities.running.isEmpty)
    }

    @Test("Not for a window that is over, not without Pro, not when they are off")
    func notWhenItMayNot() async throws {
        var armed = window(opensInHours: 3)
        armed.status = .armed
        let activities = MockLiveActivityCoordinator()

        await app(MockWindowRepository(windows: [armed]), activities, atHour: 7).reconcileOnLaunch()
        await app(MockWindowRepository(windows: [armed]), activities, entitlement: .free).reconcileOnLaunch()
        await activities.setEnabled(false)
        await app(MockWindowRepository(windows: [armed]), activities).reconcileOnLaunch()
        #expect(await activities.started.isEmpty)

        await activities.setEnabled(true)
        await app(MockWindowRepository(windows: [armed]), activities).reconcileOnLaunch()
        #expect(await activities.started.count == 1, "switched back on")
    }

    @Test("The record knows which window was shown, and since when")
    func record() throws {
        let name = "LiveActivityStartTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let record = LiveActivityRecord(defaults: defaults), id = UUID()
        #expect(record.wasShown(windowId: id, now: Self.epoch) == false)

        record.save(windowId: id, startsAt: Self.hour(1))
        #expect(record.wasShown(windowId: id, now: Self.epoch) == false)
        #expect(record.wasShown(windowId: id, now: Self.hour(1)))
        #expect(record.wasShown(windowId: UUID(), now: Self.hour(1)) == false)
    }
}
