//
//  ArmWindowViewModel.swift
//  TideWindow
//
//  E03-F01 — the arm flow. AC4 (replace) · AC5 (permission) · AC6 (degraded
//  Activity) · AC10 (reconcile on launch).
//
//  Zero SwiftUI imports. The arithmetic is in `ArmWindowUseCase`; this
//  coordinates the four side effects around it and, critically, their ORDER.
//

import Foundation
import Observation

@Observable
@MainActor
final class ArmWindowViewModel {

    /// What the View must present. One enum rather than four booleans, because
    /// these are mutually exclusive and a bool-per-case admits states like
    /// "paywall and pre-prompt at once".
    enum Prompt: Equatable {
        /// AC4: "Replace armed window" / "Keep [spot A]".
        case replaceArmed(existingSpotName: String, incoming: UUID)
        /// AC5: shown BEFORE the system prompt, never instead of it.
        case notificationPrePrompt(incoming: UUID)
        case paywall
    }

    private(set) var prompt: Prompt?

    /// AC6: an informational row, not an error. Rendered once, with "Open
    /// Settings", and explicitly WITHOUT `errorShake` — the user did not cause
    /// this and the arm did not fail.
    private(set) var liveActivityNotice: AppError?

    /// AC3: set when the Activity does not start now but by itself later, so
    /// that an empty Lock Screen is explained. Carries the ACTUAL lead in
    /// minutes: R-3.1.1's eight-hour cap can make it shorter than the setting.
    private(set) var scheduledLeadMinutes: Int?

    /// Set when it is too early to start one and the system cannot be asked to
    /// do it later. The user has to open the app again after this moment.
    private(set) var activityWaitsUntil: Date?

    /// Whether "the countdown is on your Lock Screen" is true.
    private(set) var isCountdownShowing = false

    /// AC9: the armed window stopped deriving — a rule edit changed the spans it
    /// was computed from, so §9.2 voids it. The Activity is ended and the user
    /// is TOLD, because a countdown vanishing from the Lock Screen with no
    /// explanation is indistinguishable from the app losing their commitment.
    private(set) var invalidatedNotice: AppError?

    private(set) var isArming = false
    private(set) var armedWindowId: UUID?

    // MARK: - Dependencies

    private let windows: any WindowRepository
    private let spots: any SpotRepository
    private let activities: any LiveActivityCoordinating
    private let notifications: any NotificationScheduling
    private let entitlement: any EntitlementService
    /// Only for the station's DATUM, which R-1.2.2 says must accompany any
    /// displayed height — and the Lock Screen displays one.
    private let stationIndex: any StationIndex
    private let predictions: any TidePredictionRepository
    private let forecast: any ForecastRepository
    private let clock: any AppClock

    /// TASK_5.2. Arming and disarming change `WindowStatus`, which is R-2.3.1's
    /// pin-to-position-1 — so the Windows list must re-rank. Nothing told it:
    /// that list only reloaded on a manual pull, so a user could arm a window
    /// on Spot Detail, go back, and see it still sitting in score order.
    ///
    /// A closure rather than a store reference, so this type stays free of
    /// SwiftUI and of `AppDependencies`.
    var onWindowsChanged: () -> Void = {}

    /// The PRD's stated default for `UserSettings.armLeadMinutes`. Exposed so
    /// AC5's pre-prompt copy — "notify you [N] minutes before" — can state the
    /// real number rather than a second literal that could drift from it.
    static let defaultLeadMinutes = 60

    /// R-3.1.1's `UserSettings.armLeadMinutes`. Asked for each time, not copied:
    /// Spot Detail stays alive behind the Settings tab, and a copy taken when it
    /// opened would arm with the old choice.
    private let armLeadMinutes: @MainActor () -> Int

    /// What the user chose, for the copy that promises it.
    var leadMinutes: Int { armLeadMinutes() }

    /// AC5: "the app never re-prompts". Once the system prompt has been shown,
    /// a denial is final for the lifetime of the install.
    private var hasRequestedNotificationPermission = false

    init(
        windows: any WindowRepository,
        spots: any SpotRepository,
        activities: any LiveActivityCoordinating,
        notifications: any NotificationScheduling,
        entitlement: any EntitlementService,
        stationIndex: any StationIndex,
        predictions: any TidePredictionRepository,
        forecast: any ForecastRepository,
        clock: any AppClock = SystemClock(),
        armLeadMinutes: @escaping @MainActor () -> Int = { ArmWindowViewModel.defaultLeadMinutes }
    ) {
        self.windows = windows
        self.spots = spots
        self.activities = activities
        self.notifications = notifications
        self.entitlement = entitlement
        self.stationIndex = stationIndex
        self.predictions = predictions
        self.forecast = forecast
        self.clock = clock
        self.armLeadMinutes = armLeadMinutes
    }

    // MARK: - Arming

    /// The entry point behind "Arm Window".
    ///
    /// Returns without arming when a prompt is required — the View presents it
    /// and calls back into `confirmReplace` / `proceedAfterPrePrompt`.
    func arm(windowId: UUID) async {
        guard isArming == false else { return }
        isArming = true
        defer { isArming = false }

        guard let window = try? await windows.window(id: windowId) else { return }

        let current = await entitlement.current()
        let existingArmed = try? await windows.armedWindow()
        let existingName = await spotName(for: existingArmed?.spotId)

        let refusal = ArmWindowUseCase.refusal(
            armingInto: window, entitlement: current,
            existingArmed: existingArmed, existingArmedSpotName: existingName,
            now: clock.now
        )

        switch refusal {
        case .notEntitled:
            prompt = .paywall
            return
        case .alreadyArmed(let spotName):
            // AC4: never silently replace. The user chose the first window too.
            prompt = .replaceArmed(existingSpotName: spotName, incoming: windowId)
            return
        case .windowAlreadyEnded:
            return
        case nil:
            break
        }

        // AC5: the pre-prompt comes BEFORE the system prompt, and only once.
        if await notifications.isAuthorized == false, hasRequestedNotificationPermission == false {
            prompt = .notificationPrePrompt(incoming: windowId)
            return
        }

        await commitArm(window)
    }

    /// AC4: "on confirm A's Activity is ended `.immediate` **before** B's is
    /// requested, so at no instant do two Activities exist."
    ///
    /// The ORDER is the acceptance criterion. Requesting B first and ending A
    /// after would satisfy every other assertion in this file and still put two
    /// countdowns on the Lock Screen at once.
    func confirmReplace(incoming windowId: UUID) async {
        prompt = nil
        guard isArming == false else { return }
        isArming = true
        defer { isArming = false }

        if let existing = try? await windows.armedWindow() {
            await disarm(existing, immediately: true)
        }

        guard let window = try? await windows.window(id: windowId) else { return }
        await commitArm(window)
    }

    /// AC5: "only 'Allow' triggers the system prompt; a denial still arms the
    /// window and still starts the Live Activity."
    ///
    /// - Parameter allow: false when the user chose "Not now" — the system
    ///   prompt is never shown, and the arm proceeds regardless.
    func proceedAfterPrePrompt(incoming windowId: UUID, allow: Bool) async {
        prompt = nil

        if allow {
            hasRequestedNotificationPermission = true
            _ = await notifications.requestAuthorization()
        }

        guard isArming == false else { return }
        isArming = true
        defer { isArming = false }

        guard let window = try? await windows.window(id: windowId) else { return }
        await commitArm(window)
    }

    // MARK: - Commit

    /// The four side effects, in the order the ACs require.
    private func commitArm(_ window: TideWindow) async {
        let name = await spotName(for: window.spotId) ?? ""
        await describeActivity(for: nil)

        // 1. The STORE first. If the app dies after this, the window is armed
        //    and the next launch reconciles — whereas an Activity started
        //    against an unarmed window is a countdown for something the app has
        //    no record of.
        try? await windows.setStatus(.armed, forWindow: window.id)
        armedWindowId = window.id
        onWindowsChanged()

        // 2. The lead notification. AC6: this happens even when Live Activities
        //    are unavailable, because it is the part the user actually relies on.
        if await notifications.isAuthorized {
            await scheduleReminder(for: window, spotName: name, fireAt: reminderTime(for: window))
        }

        // 3. The Activity, which is allowed to fail.
        liveActivityNotice = nil
        guard await activities.areActivitiesEnabled else {
            // AC6: NOT a failed arm. An informational notice with "Open
            // Settings", no error haptic, no shake.
            liveActivityNotice = .liveActivityUnavailable(reason: "disabled")
            return
        }

        do {
            try await startActivity(for: window)
        } catch let error as AppError {
            liveActivityNotice = error
        } catch {
            liveActivityNotice = .liveActivityUnavailable(reason: "request failed")
        }
        await describeActivity(for: window)
        await updateActivity(for: window)
    }

    // MARK: - When the Live Activity starts

    /// What the user is told about it, on arming and whenever they come back.
    private func describeActivity(for armed: TideWindow?) async {
        var lead: Int?, waitsUntil: Date?, isShowing = false
        if let armed, armed.endAt > clock.now {
            let activity = activityWindow(for: armed)
            if await activities.isScheduled(windowId: armed.id) {
                lead = ArmWindowUseCase.actualLeadMinutes(activity, window: armed)
            } else if await activities.runningActivityWindowIds().contains(armed.id) {
                isShowing = true
            } else if await activities.areActivitiesEnabled, case .whenOpened(let after) = ArmWindowUseCase
                .activityStart(activity, now: clock.now, canSchedule: activities.canSchedule) {
                waitsUntil = after
            }
        }
        scheduledLeadMinutes = lead
        activityWaitsUntil = waitsUntil
        isCountdownShowing = isShowing
    }

    private func activityWindow(for window: TideWindow) -> ActivityWindow {
        ArmWindowUseCase.activityWindow(for: window, armLeadMinutes: leadMinutes, now: clock.now)
    }

    /// Starts it, has the system start it later, or does neither when it is too
    /// early and the system cannot.
    ///
    /// Empty by default: the countdown must not wait for NOAA or the forecast.
    private func startActivity(
        for window: TideWindow, showing conditions: TideWindowActivityAttributes.ContentState = .init()
    ) async throws {
        let activity = activityWindow(for: window)
        let start = ArmWindowUseCase.activityStart(activity, now: clock.now, canSchedule: activities.canSchedule)
        let name = await spotName(for: window.spotId) ?? ""

        let later: LaterStart?
        switch start {
        case .now:
            later = nil
        case .scheduled(let date):
            later = LaterStart(at: date, alert: LeadNotificationContent.make(
                spotName: name, spotId: window.spotId, window: window, fireAt: date
            ))
        case .whenOpened:
            return
        }
        try await activities.start(
            windowId: window.id, spotName: name, activity: activity,
            // FROZEN at arm time, and the datum travels with the height.
            scoreAtArm: window.score, datum: await datum(forSpot: window.spotId),
            conditions: conditions, later: later
        )
    }

    /// Not on the Lock Screen yet: it was too early for one, or they were
    /// switched off. Starts it if it can be started now.
    private func startMissingActivity(for window: TideWindow, running: [UUID]) async {
        if running.contains(window.id) {
            let start = ArmWindowUseCase.activityStart(
                activityWindow(for: window), now: clock.now, canSchedule: activities.canSchedule
            )
            guard start == .now, await activities.isScheduled(windowId: window.id) else { return }
        }
        guard window.endAt > clock.now,
              await activities.wasShown(windowId: window.id, now: clock.now) == false,
              await activities.areActivitiesEnabled,
              await entitlement.current() == .pro
        else { return }
        // A failure is not reported: the user did not ask for this just now, and
        // it is tried again the next time the app is opened.
        try? await startActivity(for: window)
    }

    // MARK: - What the Live Activity shows

    /// The tide and wind of the armed window, from the same sources as its row.
    /// Whatever cannot be fetched keeps what is already shown.
    private func updateActivity(for window: TideWindow) async {
        guard let shown = await activities.conditions(windowId: window.id),
              let spot = try? await spots.fetch(id: window.spotId)
        else { return }
        var next = shown

        // Twelve hours either side reaches the high and the low around it.
        if let stationId = spot.stationId,
           let extremes = try? await predictions.extremes(
               stationId: stationId,
               from: window.startAt.addingTimeInterval(-12 * 3600),
               to: window.endAt.addingTimeInterval(12 * 3600)
           ),
           let open = TideInterpolation.height(at: window.startAt, extremes: extremes),
           let close = TideInterpolation.height(at: window.endAt, extremes: extremes) {
            next.heightAtOpenMeters = open
            next.heightAtCloseMeters = close
        }

        if let samples = try? await forecast.samples(
            latitude: spot.forecastLatitude, longitude: spot.forecastLongitude, covering: window.forecastSpan
        ), let strongest = window.forecast(from: samples).samples.max(by: { $0.peakWindMps < $1.peakWindMps }) {
            next.wind = .init(
                knots: Int((strongest.peakWindMps * ScoringUseCaseImpl.metresPerSecondToKnots).rounded()),
                fromCompass: WindowsViewModel.compass(strongest.windFromDegrees),
                isGust: strongest.windGustMps != nil,
                fetchedAt: strongest.fetchedAt, isStale: false
            )
        }
        let isScheduled = await activities.isScheduled(windowId: window.id)
        if let fetchedAt = next.wind?.fetchedAt {
            // As of the moment it is first seen.
            let seenAt = isScheduled ? activityWindow(for: window).start : clock.now
            next.wind?.isStale = seenAt.timeIntervalSince(fetchedAt) > ScoringUseCaseImpl.staleAfter
        }

        guard next != shown else { return }
        if isScheduled {
            // The system takes no updates before the start, only a new request.
            // One it refuses leaves the old one in place.
            try? await startActivity(for: window, showing: next)
        } else {
            await activities.update(windowId: window.id, conditions: next)
        }
    }

    // MARK: - The reminder

    private func reminderTime(for window: TideWindow) -> Date {
        window.startAt.addingTimeInterval(-Double(leadMinutes) * 60)
    }

    private func scheduleReminder(for window: TideWindow, spotName: String, fireAt: Date) async {
        try? await notifications.scheduleLeadOnly(
            LeadNotificationContent.make(
                spotName: spotName, spotId: window.spotId, window: window, fireAt: fireAt
            ),
            fireAt: fireAt
        )
    }

    /// The lead time changed in Settings: the window already armed follows it,
    /// and so does a Live Activity that has not started yet.
    func leadTimeChanged() async {
        await rescheduleReminder()
        guard let armed = try? await windows.armedWindow(),
              await activities.isScheduled(windowId: armed.id),
              let shown = await activities.conditions(windowId: armed.id)
        else { return }
        try? await startActivity(for: armed, showing: shown)
    }

    /// When the new time has passed there is nothing to move the reminder to,
    /// and it stays where it was. A late reminder is worth more than none.
    private func rescheduleReminder() async {
        guard await notifications.isAuthorized,
              let armed = try? await windows.armedWindow()
        else { return }
        let name = await spotName(for: armed.spotId) ?? ""
        let fireAt = reminderTime(for: armed)
        guard fireAt > clock.now else { return }
        await scheduleReminder(for: armed, spotName: name, fireAt: fireAt)
    }

    // MARK: - Disarm

    func disarm(_ window: TideWindow, immediately: Bool = true) async {
        await activities.end(windowId: window.id, immediately: immediately)
        await notifications.cancelLead()
        try? await windows.setStatus(.scored, forWindow: window.id)
        if armedWindowId == window.id { armedWindowId = nil }
        await describeActivity(for: nil)
        onWindowsChanged()
    }

    // MARK: - AC9 invalidation

    /// AC9: "the armed window is re-derived, and because its identity may no
    /// longer exist the app disarms it with `AppError.dataInvalidated(reason:)`,
    /// ends the Activity `.immediate`, and surfaces the new top window
    /// highlighted but **not** auto-armed."
    ///
    /// Called after anything that re-derives windows for a spot — today that is
    /// a refresh; at F-008 it will also be the Rule Editor's save. The
    /// `voided` status is written by `WindowRepository.upsert` when a committed
    /// window stops deriving, so this reads a fact rather than recomputing one.
    ///
    /// NOT auto-re-arming is the point. The user committed to a specific window;
    /// silently moving that commitment to a different one would be the app
    /// making the decision it exists to help them make.
    func disarmIfInvalidated() async {
        // Looked up by the id THIS view model armed, not via `armedWindow()`.
        //
        // `armedWindow()` filters to `.armed`/`.running` by definition, so a
        // window that has just been VOIDED is exactly the one it will never
        // return — the first version of this method guarded on
        // `armedWindow()?.status == .voided`, a condition that could not fire.
        guard let windowId = armedWindowId,
              let window = try? await windows.window(id: windowId),
              window.status == .voided
        else { return }

        await activities.end(windowId: windowId, immediately: true)
        await notifications.cancelLead()
        armedWindowId = nil
        await describeActivity(for: nil)
        // Once it is over, its going is not news.
        guard window.endAt > clock.now else { return }
        invalidatedNotice = .dataInvalidated(reason: "predictions changed")
    }

    func dismissInvalidatedNotice() {
        invalidatedNotice = nil
    }

    // MARK: - AC10 reconciliation

    /// "On next launch the app reconciles `Activity.activities` against the
    /// store, and any Activity whose window no longer exists is ended
    /// `.immediate`."
    ///
    /// A force-quit leaves the system rendering an Activity the app has no
    /// record of — a countdown for a window that may have been voided by a rule
    /// edit or purged. Reconciling on launch is the only chance to catch it.
    func reconcileOnLaunch() async {
        await WindowCompletion.completeEnded(in: windows, now: clock.now)
        let running = await activities.runningActivityWindowIds()
        let armed: TideWindow?
        do {
            armed = try await windows.armedWindow()
        } catch {
            // Not "nothing is armed". Ending the countdown or the reminder on a
            // store that would not open could cost the user their window.
            return
        }

        armedWindowId = armed?.id

        // R-3.2.1 allows one reminder, and it is for the armed window. With
        // nothing armed it is for a window that is gone.
        if armedWindowId == nil { await notifications.cancelLead() }

        for windowId in running {
            let window = try? await windows.window(id: windowId)

            let isOrphan = window == nil
            let isNoLongerCommitted = window.map {
                $0.status != .armed && $0.status != .running
            } ?? false

            if isOrphan || isNoLongerCommitted {
                // R-3.1.2: one that ran to its end stays readable for 15 minutes.
                await activities.end(windowId: windowId, immediately: window?.status != .completed)
                if window == nil {
                    // Nothing to say to the user: the window is gone, and so is
                    // the Activity. Telling them about a window they can no
                    // longer act on is noise.
                    AppLogger.ui.info("Ended an orphaned Live Activity on launch")
                }
            }
        }

        // The app is open, which is the only time it can push.
        if let armed {
            await startMissingActivity(for: armed, running: running)
        }
        await describeActivity(for: armed)
        if let armed { await updateActivity(for: armed) }
    }

    // MARK: - Helpers

    /// R-1.2.2: never hardcoded. Great Lakes stations publish LWD, and an
    /// "MLLW" literal would put a wrong datum next to a right height — which
    /// AP-05 treats as worse than showing no height at all.
    private func datum(forSpot spotId: UUID) async -> String {
        guard let spot = try? await spots.fetch(id: spotId),
              let stationId = spot.stationId,
              let station = try? await stationIndex.station(id: stationId)
        else { return "" }
        return station.datum
    }

    private func spotName(for spotId: UUID?) async -> String? {
        guard let spotId else { return nil }
        return try? await spots.fetch(id: spotId).name
    }

    func dismissPrompt() {
        prompt = nil
    }

    func dismissLiveActivityNotice() {
        liveActivityNotice = nil
    }
}
