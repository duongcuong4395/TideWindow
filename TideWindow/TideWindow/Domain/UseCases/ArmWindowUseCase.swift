//
//  ArmWindowUseCase.swift
//  TideWindow
//
//  R-3.1.1 Single Armed Window · R-3.1.2 Duration Cap and Forced End · UT-301/302.
//
//  The ARITHMETIC of arming, separated from ActivityKit entirely. Computing
//  `activityStart`/`activityEnd` and enforcing HIG-01's eight-hour cap are pure
//  functions of four inputs, and keeping them here means the cap is testable
//  without a device, a widget extension, or an entitlement — none of which a
//  unit test can produce.
//
//  HIG-01 is the reason the cap exists at all: "a Live Activity must not be
//  offered for a task exceeding eight hours". A request that violates it is
//  rejected by the system, so an unclamped window would fail to arm at the
//  moment the user committed to it — the worst possible time to discover it.
//

import Foundation

/// The computed lifetime of a Live Activity for one window.
struct ActivityWindow: Equatable, Sendable {
    let start: Date
    /// When the window itself opens: what the countdown is to. `start` is ahead
    /// of it by the user's lead time.
    let opensAt: Date
    let end: Date
    /// R-3.1.2: `staleDate` is `endAt + 15 min`, so a terminated app renders the
    /// stale presentation rather than a wrong countdown.
    let staleDate: Date
    /// True when the eight-hour cap moved `start` later than the user's lead
    /// time asked for. The View shows a `.footnote` saying so (AC3) rather than
    /// silently giving the user less warning than they configured.
    let wasClampedByEightHourCap: Bool

    var duration: TimeInterval { end.timeIntervalSince(start) }
}

/// Why an arm attempt was refused. Each maps to a distinct recovery in §9.4 —
/// a single `.failed` would collapse "buy Pro", "replace the other window" and
/// "turn Live Activities on in Settings" into one dead end.
enum ArmRefusal: Equatable, Sendable {
    case notEntitled
    case alreadyArmed(spotName: String)
    case windowAlreadyEnded

    var error: AppError {
        switch self {
        case .notEntitled:
            return .entitlementRequired(feature: "liveActivity")
        case .alreadyArmed(let spotName):
            return .windowAlreadyArmed(spotName: spotName)
        case .windowAlreadyEnded:
            return .validationFailed(field: "window.endAt", reason: "past")
        }
    }
}

enum ArmWindowUseCase {

    /// HIG-01, via R-3.1.2. Eight hours exactly.
    static let maximumActivityDuration: TimeInterval = 8 * 3600

    /// R-3.1.2: the Activity lingers 15 minutes past `endAt` so the final state
    /// is briefly readable, then the system removes it.
    static let dismissalTail: TimeInterval = 15 * 60

    /// R-3.1.1's precondition set. Returns nil when the arm may proceed.
    ///
    /// `areActivitiesEnabled` is deliberately NOT part of this: AC6 says a
    /// window with Live Activities disabled still ARMS — the lead notification
    /// still schedules, and the user sees an informational row, not a failure.
    /// Treating it as a precondition here would refuse an arm the PRD requires
    /// to succeed.
    static func refusal(
        armingInto window: TideWindow,
        entitlement: Entitlement,
        existingArmed: TideWindow?,
        existingArmedSpotName: String?,
        now: Date
    ) -> ArmRefusal? {
        guard entitlement == .pro else { return .notEntitled }
        guard window.endAt > now else { return .windowAlreadyEnded }

        if let existingArmed, existingArmed.id != window.id {
            return .alreadyArmed(spotName: existingArmedSpotName ?? "")
        }
        return nil
    }

    /// R-3.1.1's arithmetic:
    ///
    ///   activityStart = max(now, startAt − armLeadMinutes × 60)
    ///   activityEnd   = endAt
    ///   if activityEnd − activityStart > 8 h  →  activityStart = activityEnd − 8 h
    ///
    /// The `max(now, …)` matters as much as the cap: a window starting in 20
    /// minutes with a 3-hour lead would otherwise request an Activity that began
    /// in the past, which the system rejects.
    static func activityWindow(
        for window: TideWindow,
        armLeadMinutes: Int,
        now: Date
    ) -> ActivityWindow {
        let requestedStart = window.startAt.addingTimeInterval(-Double(armLeadMinutes) * 60)
        var start = max(now, requestedStart)
        let end = window.endAt

        var clamped = false
        if end.timeIntervalSince(start) > maximumActivityDuration {
            start = end.addingTimeInterval(-maximumActivityDuration)
            clamped = true
        }

        return ActivityWindow(
            start: start,
            opensAt: window.startAt,
            end: end,
            staleDate: end.addingTimeInterval(dismissalTail),
            wasClampedByEightHourCap: clamped
        )
    }

    enum ActivityStart: Equatable, Sendable {
        case now
        /// The system starts it by itself.
        case scheduled(Date)
        /// The system cannot be asked in advance (before iOS 26). It starts the
        /// next time the app is open after this moment.
        case whenOpened(after: Date)
    }

    /// The system ends an Activity eight hours after it starts. One started any
    /// earlier than that before the END is gone before the window is (G17).
    ///
    /// Within eight hours it starts at once, even ahead of the lead time: it can
    /// last, and it then depends on nothing that happens later.
    static func activityStart(_ activity: ActivityWindow, now: Date, canSchedule: Bool) -> ActivityStart {
        let earliest = activity.end.addingTimeInterval(-maximumActivityDuration)
        guard now < earliest else { return .now }
        return canSchedule ? .scheduled(activity.start) : .whenOpened(after: earliest)
    }

    /// When the system should draw the Activity again without the app. Before
    /// the opening that is the opening, so that its one-line countdown can turn
    /// from "opens in" to "closes in". After it, R-3.1.1's fifteen minutes past
    /// the end.
    static func staleDate(opensAt: Date, end: Date, now: Date) -> Date {
        now < opensAt ? opensAt : end.addingTimeInterval(dismissalTail)
    }

    /// AC3's copy needs the number of hours of warning the user will ACTUALLY
    /// get, which is not `armLeadMinutes` once the cap has bitten.
    static func actualLeadMinutes(_ activity: ActivityWindow, window: TideWindow) -> Int {
        Int((window.startAt.timeIntervalSince(activity.start) / 60).rounded())
    }
}
