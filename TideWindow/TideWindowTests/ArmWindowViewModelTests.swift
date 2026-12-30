//
//  ArmWindowViewModelTests.swift
//  TideWindowTests
//
//  E03-F01 AC4 (CONCURRENT) · AC5 (PERMISSION) · AC6 (ERROR_RECOVERY) ·
//  AC10 (INTERRUPTED_FLOW).
//
//  Several of these ACs are about ORDER and about what must NOT happen, which
//  is where an outcome-only assertion quietly passes: "one Activity is running
//  at the end" is true whether or not two existed in the middle.
//

import Foundation
import Testing
@testable import TideWindow

@MainActor
@Suite("Arm flow — E03-F01")
struct ArmWindowViewModelTests {

    private static let epoch = Date(timeIntervalSince1970: 1_786_000_000)

    private let spotA = Spot(
        id: UUID(uuid: (0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0xA1)), name: "Bodega Head",
        latitude: 38.3, longitude: -123.05, status: .active,
        createdAt: epoch, updatedAt: epoch, sortIndex: 0, stationId: "9414290"
    )
    private let spotB = Spot(
        id: UUID(uuid: (0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0xB1)), name: "Drakes Estero",
        latitude: 38.04, longitude: -122.93, status: .active,
        createdAt: epoch, updatedAt: epoch, sortIndex: 1, stationId: "9414290"
    )

    private func window(
        for spot: Spot, startsInHours: Double = 3, status: WindowStatus = .scored
    ) -> TideWindow {
        let start = Self.epoch.addingTimeInterval(startsInHours * 3600)
        return TideWindow(
            id: UUID(), spotId: spot.id, startAt: start,
            endAt: start.addingTimeInterval(2 * 3600),
            midHeightMeters: 1, score: 82, verdict: .go, confidence: .full,
            status: status, tideFactor: 1, windFactor: 1, conditionFactor: 1,
            rationale: "", scoredAt: Self.epoch
        )
    }

    private func makeSUT(
        windows: [TideWindow],
        activities: MockLiveActivityCoordinator = MockLiveActivityCoordinator(),
        notifications: MockNotificationScheduler = MockNotificationScheduler(authorized: true),
        entitlement: Entitlement = .pro
    ) -> (ArmWindowViewModel, MockWindowRepository, MockLiveActivityCoordinator, MockNotificationScheduler) {
        let repository = MockWindowRepository(windows: windows)
        let sut = ArmWindowViewModel(
            windows: repository,
            spots: MockSpotRepository(spots: [spotA, spotB]),
            activities: activities,
            notifications: notifications,
            entitlement: MockEntitlementService(entitlement: entitlement),
            stationIndex: MockStationIndex(),
            predictions: MockTidePredictionRepository(), forecast: MockForecastRepository(),
            clock: FixedClock(at: Self.epoch)
        )
        return (sut, repository, activities, notifications)
    }

    // MARK: - Happy path

    @Test("Arming stores the status, schedules the lead, and starts the Activity")
    func armDoesAllThree() async throws {
        let w = window(for: spotA)
        let (sut, repository, activities, notifications) = makeSUT(windows: [w])

        await sut.arm(windowId: w.id)

        #expect(try await repository.window(id: w.id)?.status == .armed)
        #expect(await notifications.pendingRequestCount() == 1)
        #expect(await activities.started.count == 1)
        #expect(await activities.started.first?.spotName == "Bodega Head")
        #expect(sut.liveActivityNotice == nil)

        // R-1.2.2 / AP-05: the Lock Screen shows a height, so it must carry the
        // datum — and from the STATION, never a hardcoded "MLLW". The first
        // version of the coordinator hardcoded both this and scoreAtArm.
        let started = try #require(await activities.started.first)
        #expect(started.scoreAtArm == w.score, "frozen at arm time, not recomputed")
        #expect(started.datum.isEmpty == false, "a height without its datum is AP-05")
    }

    /// R-3.1.1: the Activity's start comes from `ArmWindowUseCase`, so the 8 h
    /// cap reaches ActivityKit rather than stopping at the use case.
    @Test("The Activity is requested with the clamped window, not the raw one")
    func activityCarriesTheClampedWindow() async throws {
        let long = TideWindow(
            id: UUID(), spotId: spotA.id,
            startAt: Self.epoch.addingTimeInterval(3 * 3600),
            // 8 h window. With the ViewModel's default 60-minute lead that is a
            // 9 h request, which is what trips the cap. A 6 h window would be
            // 7 h total and legitimately NOT clamped — my first version of this
            // test asserted a clamp that correctly did not happen.
            endAt: Self.epoch.addingTimeInterval(11 * 3600),
            midHeightMeters: 1, score: 82, verdict: .go, confidence: .full,
            status: .scored, tideFactor: 1, windFactor: 1, conditionFactor: 1,
            rationale: "", scoredAt: Self.epoch
        )
        let (sut, _, activities, _) = makeSUT(windows: [long])

        await sut.arm(windowId: long.id)

        let requested = try #require(await activities.started.first?.activity)
        #expect(requested.duration == ArmWindowUseCase.maximumActivityDuration)
        #expect(requested.wasClampedByEightHourCap == true)
    }

    // MARK: - AC4 CONCURRENT

    @Test("Arming a second window prompts to replace rather than silently swapping")
    func secondArmPrompts() async throws {
        let a = window(for: spotA, status: .armed)
        let b = window(for: spotB, startsInHours: 6)
        let (sut, _, activities, _) = makeSUT(windows: [a, b])

        await sut.arm(windowId: b.id)

        #expect(sut.prompt == .replaceArmed(existingSpotName: "Bodega Head", incoming: b.id))
        #expect(await activities.started.isEmpty, "nothing was armed behind the dialog")
    }

    /// The AC verbatim: "on confirm A's Activity is ended `.immediate` **before**
    /// B's is requested, so at no instant do two Activities exist."
    ///
    /// Asserting only the end state — one Activity running — would pass even if
    /// B were requested first and A ended afterwards, which is exactly the
    /// window in which two countdowns appear on the Lock Screen. So the
    /// assertion is on the ORDER of the recorded calls.
    @Test("Replacing ends the old Activity BEFORE requesting the new one")
    func replaceEndsBeforeItStarts() async throws {
        let a = window(for: spotA, status: .armed)
        let b = window(for: spotB, startsInHours: 6)
        let (sut, repository, activities, _) = makeSUT(windows: [a, b])

        await sut.confirmReplace(incoming: b.id)

        let ended = await activities.ended
        let started = await activities.started

        #expect(ended.count == 1)
        #expect(ended.first?.windowId == a.id)
        #expect(ended.first?.immediately == true, "a replaced window gets no 15-minute tail")
        #expect(started.count == 1)
        #expect(started.first?.windowId == b.id)

        // THE ordering assertion. Everything above this line passes for
        // `start(B); end(A)` too — same final arrays, same running set — which
        // is precisely the sequence in which two countdowns coexist. Only the
        // interleaved event log can tell the two apart.
        #expect(
            await activities.events == [
                .ended(a.id, immediately: true),
                .started(b.id),
            ],
            "AC4: the old Activity must be gone before the new one is requested"
        )
        #expect(await activities.runningActivityWindowIds() == [b.id])
        #expect(try await repository.window(id: a.id)?.status == .scored)
        #expect(try await repository.window(id: b.id)?.status == .armed)
    }

    @Test("Exactly one window is armed after a replace")
    func exactlyOneArmedAfterReplace() async throws {
        let a = window(for: spotA, status: .armed)
        let b = window(for: spotB, startsInHours: 6)
        let (sut, repository, _, _) = makeSUT(windows: [a, b])

        await sut.confirmReplace(incoming: b.id)

        #expect(try await repository.armedWindow()?.id == b.id)
    }

    // MARK: - AC5 PERMISSION

    /// "Only 'Allow' triggers the system prompt." The pre-prompt is a sheet the
    /// app owns; the system prompt is one-shot and irreversible, so spending it
    /// without consent is the thing this AC exists to prevent.
    @Test("The pre-prompt appears before any system prompt")
    func prePromptComesFirst() async throws {
        let w = window(for: spotA)
        let notifications = MockNotificationScheduler(authorized: false)
        let (sut, _, _, _) = makeSUT(windows: [w], notifications: notifications)

        await sut.arm(windowId: w.id)

        #expect(sut.prompt == .notificationPrePrompt(incoming: w.id))
        #expect(await notifications.authorizationRequestCount == 0, "the system was never asked")
    }

    @Test("Choosing Not now never asks the system, and still arms")
    func notNowStillArms() async throws {
        let w = window(for: spotA)
        let notifications = MockNotificationScheduler(authorized: false)
        let (sut, repository, activities, _) = makeSUT(windows: [w], notifications: notifications)

        await sut.proceedAfterPrePrompt(incoming: w.id, allow: false)

        #expect(await notifications.authorizationRequestCount == 0)
        #expect(try await repository.window(id: w.id)?.status == .armed)
        #expect(await activities.started.count == 1, "AC5: the Live Activity still starts")
    }

    /// "A denial still arms the window and still starts the Live Activity, and
    /// the app never re-prompts."
    @Test("A denial arms anyway and is never asked again")
    func denialArmsAndIsFinal() async throws {
        let w = window(for: spotA)
        let notifications = MockNotificationScheduler(authorized: false, grantOnRequest: false)
        let (sut, repository, activities, _) = makeSUT(windows: [w], notifications: notifications)

        await sut.proceedAfterPrePrompt(incoming: w.id, allow: true)

        #expect(await notifications.authorizationRequestCount == 1)
        #expect(try await repository.window(id: w.id)?.status == .armed)
        #expect(await activities.started.count == 1)
        #expect(await notifications.pendingRequestCount() == 0, "denied — nothing scheduled")

        // Arming again must not re-prompt.
        await sut.arm(windowId: w.id)
        #expect(await notifications.authorizationRequestCount == 1, "AC5: never re-prompts")
    }

    // MARK: - AC6 ERROR_RECOVERY

    /// "The window transitions to `armed` anyway, the lead notification
    /// schedules, `AppError.liveActivityUnavailable` renders as a one-time
    /// inline row, and the app does not treat this as a failed arm."
    @Test("Live Activities disabled still arms and still schedules the lead")
    func disabledActivitiesStillArms() async throws {
        let w = window(for: spotA)
        let activities = MockLiveActivityCoordinator(enabled: false)
        let (sut, repository, _, notifications) = makeSUT(windows: [w], activities: activities)

        await sut.arm(windowId: w.id)

        #expect(try await repository.window(id: w.id)?.status == .armed, "NOT a failed arm")
        #expect(await notifications.pendingRequestCount() == 1, "the part the user relies on")
        #expect(sut.liveActivityNotice == .liveActivityUnavailable(reason: "disabled"))
        #expect(await activities.started.isEmpty)
    }

    @Test("An Activity request that throws is a notice, not a failed arm")
    func throwingActivityIsANotice() async throws {
        let w = window(for: spotA)
        let activities = MockLiveActivityCoordinator()
        await activities.setError(.liveActivityUnavailable(reason: "system refused"))
        let (sut, repository, _, _) = makeSUT(windows: [w], activities: activities)

        await sut.arm(windowId: w.id)

        #expect(try await repository.window(id: w.id)?.status == .armed)
        #expect(sut.liveActivityNotice == .liveActivityUnavailable(reason: "system refused"))
    }

    // MARK: - Entitlement

    @Test("A free user gets the paywall and nothing is armed")
    func freeUserGetsPaywall() async throws {
        let w = window(for: spotA)
        let (sut, repository, activities, notifications) = makeSUT(windows: [w], entitlement: .free)

        await sut.arm(windowId: w.id)

        #expect(sut.prompt == .paywall)
        #expect(try await repository.window(id: w.id)?.status == .scored)
        #expect(await activities.started.isEmpty)
        #expect(await notifications.pendingRequestCount() == 0)
    }

    // MARK: - Disarm

    @Test("Disarming ends the Activity, cancels the lead and restores .scored")
    func disarmUndoesAllThree() async throws {
        let w = window(for: spotA)
        let (sut, repository, activities, notifications) = makeSUT(windows: [w])
        await sut.arm(windowId: w.id)

        let armed = try #require(try await repository.window(id: w.id))
        await sut.disarm(armed)

        #expect(await activities.ended.first?.immediately == true)
        #expect(await notifications.pendingRequestCount() == 0)
        #expect(try await repository.window(id: w.id)?.status == .scored)
        #expect(sut.armedWindowId == nil)
    }

    // MARK: - AC10 INTERRUPTED_FLOW

    /// "On next launch the app reconciles `Activity.activities` against the
    /// store, and any Activity whose window no longer exists is ended
    /// `.immediate`."
    ///
    /// A force-quit leaves the system rendering a countdown the app has no
    /// record of — for a window that may have been voided by a rule edit or
    /// purged entirely.
    @Test("An Activity whose window is gone is ended on launch")
    func orphanedActivityIsEnded() async throws {
        let ghost = UUID()
        let activities = MockLiveActivityCoordinator(running: [ghost])
        let (sut, _, _, _) = makeSUT(windows: [], activities: activities)

        await sut.reconcileOnLaunch()

        #expect(await activities.ended.first?.windowId == ghost)
        #expect(await activities.ended.first?.immediately == true)
        #expect(await activities.runningActivityWindowIds().isEmpty)
    }

    /// The §9.2 case: a rule edit VOIDED the window while the app was closed.
    /// The Activity is still running against it.
    @Test("An Activity whose window is no longer armed is ended on launch")
    func voidedWindowsActivityIsEnded() async throws {
        let voided = window(for: spotA, status: .voided)
        let activities = MockLiveActivityCoordinator(running: [voided.id])
        let (sut, _, _, _) = makeSUT(windows: [voided], activities: activities)

        await sut.reconcileOnLaunch()

        #expect(await activities.ended.first?.windowId == voided.id)
    }

    /// The reconciliation must not be overzealous: a legitimately armed window
    /// whose Activity is running is the normal case, and ending it would
    /// silently disarm the user on every launch.
    @Test("A genuinely armed window keeps its Activity")
    func armedWindowSurvivesReconciliation() async throws {
        let armed = window(for: spotA, status: .armed)
        let activities = MockLiveActivityCoordinator(running: [armed.id])
        let (sut, _, _, _) = makeSUT(windows: [armed], activities: activities)

        await sut.reconcileOnLaunch()

        #expect(await activities.ended.isEmpty, "this is the normal case, not an orphan")
        #expect(sut.armedWindowId == armed.id)
    }
}

// MARK: - AC3 clamp footnote · AC7 reduce motion · AC9 invalidation

@MainActor
@Suite("Arm flow, remaining ACs — E03-F01 AC3 · AC7 · AC9")
struct ArmRemainingACTests {

    private static let epoch = Date(timeIntervalSince1970: 1_786_000_000)

    private let spot = Spot(
        id: UUID(uuid: (0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0xA1)), name: "Bodega Head",
        latitude: 38.3, longitude: -123.05, status: .active,
        createdAt: epoch, updatedAt: epoch, sortIndex: 0, stationId: "9414290"
    )

    private func makeSUT(
        windows: [TideWindow],
        activities: MockLiveActivityCoordinator = MockLiveActivityCoordinator()
    ) -> (ArmWindowViewModel, MockWindowRepository, MockLiveActivityCoordinator, MockNotificationScheduler) {
        let repository = MockWindowRepository(windows: windows)
        let notifications = MockNotificationScheduler(authorized: true)
        let sut = ArmWindowViewModel(
            windows: repository, spots: MockSpotRepository(spots: [spot]),
            activities: activities, notifications: notifications,
            entitlement: MockEntitlementService(entitlement: .pro),
            stationIndex: MockStationIndex(),
            predictions: MockTidePredictionRepository(), forecast: MockForecastRepository(), clock: FixedClock(at: Self.epoch)
        )
        return (sut, repository, activities, notifications)
    }

    private func window(lastsHours: Double, status: WindowStatus = .scored) -> TideWindow {
        let start = Self.epoch.addingTimeInterval(3 * 3600)
        return TideWindow(
            id: UUID(), spotId: spot.id, startAt: start,
            endAt: start.addingTimeInterval(lastsHours * 3600),
            midHeightMeters: 1, score: 82, verdict: .go, confidence: .full,
            status: status, tideFactor: 1, windFactor: 1, conditionFactor: 1,
            rationale: "", scoredAt: Self.epoch
        )
    }

    // MARK: - AC3

    /// "The app shows a `.footnote` 'Live Activity starts 5 hours before the
    /// window'" — the ACTUAL lead after the cap, which is NOT the configured one.
    ///
    /// AC3's own numbers: a 6 h window with `armLeadMinutes = 180` is a 9 h
    /// request, the cap trims it to 8 h, so 2 h of lead survives out of the 3 h
    /// asked for. Reporting 180 would tell the user they have an hour less
    /// warning than they do.
    @Test("A clamped arm reports the real lead, not the configured one")
    func clampReportsActualLead() async throws {
        let w = window(lastsHours: 6)
        let repository = MockWindowRepository(windows: [w])
        let sut = ArmWindowViewModel(
            windows: repository, spots: MockSpotRepository(spots: [spot]),
            activities: MockLiveActivityCoordinator(),
            notifications: MockNotificationScheduler(authorized: true),
            entitlement: MockEntitlementService(entitlement: .pro),
            stationIndex: MockStationIndex(),
            predictions: MockTidePredictionRepository(), forecast: MockForecastRepository(), clock: FixedClock(at: Self.epoch),
            armLeadMinutes: { 180 }
        )

        await sut.arm(windowId: w.id)

        #expect(sut.scheduledLeadMinutes == 120, "8 h cap − 6 h window = 2 h, not the 3 h requested")
        #expect(sut.scheduledLeadMinutes != 180)
    }

    @Test("An unclamped arm shows no footnote at all")
    func unclampedShowsNoFootnote() async throws {
        let w = window(lastsHours: 2)
        let (sut, _, _, _) = makeSUT(windows: [w])

        await sut.arm(windowId: w.id)

        #expect(sut.scheduledLeadMinutes == nil, "restating the user's own setting is noise")
    }

    // MARK: - AC9

    /// "The armed window is re-derived, and because its identity may no longer
    /// exist the app disarms it, ends the Activity `.immediate`, and surfaces
    /// the new top window highlighted but NOT auto-armed."
    @Test("A voided armed window is disarmed and the user is told")
    func voidedWindowIsDisarmed() async throws {
        let w = window(lastsHours: 2)
        let (sut, repository, activities, notifications) = makeSUT(windows: [w])
        await sut.arm(windowId: w.id)

        // What WindowRepository.upsert does when a committed window stops
        // deriving (§9.2).
        try await repository.setStatus(.voided, forWindow: w.id)
        await sut.disarmIfInvalidated()

        #expect(sut.invalidatedNotice == .dataInvalidated(reason: "predictions changed"))
        #expect(await activities.ended.last?.immediately == true)
        #expect(await notifications.pendingRequestCount() == 0)
        #expect(sut.armedWindowId == nil, "AC9: NOT auto-re-armed onto another window")
    }

    /// The guard must not fire on a healthy armed window — an over-eager
    /// invalidation would disarm the user on every refresh.
    @Test("A still-armed window is left alone")
    func healthyArmedWindowSurvives() async throws {
        let w = window(lastsHours: 2)
        let (sut, _, activities, _) = makeSUT(windows: [w])
        await sut.arm(windowId: w.id)
        let endedAfterArm = await activities.ended.count

        await sut.disarmIfInvalidated()

        #expect(sut.invalidatedNotice == nil)
        #expect(await activities.ended.count == endedAfterArm)
        #expect(sut.armedWindowId == w.id)
    }

    /// The first version of this method guarded on `armedWindow()?.status ==
    /// .voided`. `armedWindow()` filters to `.armed`/`.running` BY DEFINITION,
    /// so a voided window is precisely what it never returns — the condition
    /// could not fire. This test exists to keep the lookup on the tracked id.
    @Test("Invalidation is detected even though armedWindow() excludes voided")
    func voidedIsNotVisibleThroughArmedWindow() async throws {
        let w = window(lastsHours: 2)
        let (sut, repository, _, _) = makeSUT(windows: [w])
        await sut.arm(windowId: w.id)
        try await repository.setStatus(.voided, forWindow: w.id)

        #expect(try await repository.armedWindow() == nil, "the trap: it looks like nothing is armed")

        await sut.disarmIfInvalidated()
        #expect(sut.invalidatedNotice != nil, "and yet the invalidation must still be found")
    }
}
