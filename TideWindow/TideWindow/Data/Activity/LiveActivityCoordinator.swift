//
//  LiveActivityCoordinator.swift
//  TideWindow
//
//  The real ActivityKit implementation of `LiveActivityCoordinating`.
//  R-3.1.1 (request) · R-3.1.2 (duration cap and forced end).
//
//  Everything decidable without the framework already happened in
//  `ArmWindowUseCase`. What is left here genuinely needs ActivityKit, and is
//  therefore what a unit test cannot reach — which is precisely why the seam
//  exists and why this file is kept as thin as it is.
//

import Foundation
import ActivityKit

actor LiveActivityCoordinator: LiveActivityCoordinating {

    var areActivitiesEnabled: Bool {
        // Read fresh every time. The user can switch Live Activities off in
        // Settings while the app is running, and a value cached at launch would
        // have the app confidently request an Activity the system will refuse.
        ActivityAuthorizationInfo().areActivitiesEnabled
    }

    private let record: LiveActivityRecord

    init(record: LiveActivityRecord = LiveActivityRecord()) {
        self.record = record
    }

    nonisolated var canSchedule: Bool {
        if #available(iOS 26.0, *) { true } else { false }
    }

    func start(
        windowId: UUID, spotName: String, activity: ActivityWindow,
        scoreAtArm: Int, datum: String,
        conditions: TideWindowActivityAttributes.ContentState, later: LaterStart?
    ) async throws {
        // R-3.1.1's post-condition is EXACTLY ONE Activity. Requesting a second
        // while one is live is how two countdowns end up on the Lock Screen, so
        // the invariant is enforced here as well as in the ViewModel — this is
        // the last place before the system, and the ViewModel is not the only
        // possible caller.
        //
        // One waiting for this same window is on no screen yet. It goes after
        // the new one is accepted, so a refusal leaves it in place.
        var waiting: Set<String> = []
        for existing in Activity<TideWindowActivityAttributes>.activities {
            if existing.isWaiting, existing.attributes.windowId == windowId {
                waiting.insert(existing.id)
            } else {
                await existing.end(nil, dismissalPolicy: .immediate)
            }
        }
        let frozenScore = Activity<TideWindowActivityAttributes>.activities
            .first { waiting.contains($0.id) }?.attributes.scoreAtArm

        let attributes = Self.attributes(
            windowId: windowId, spotName: spotName, activity: activity,
            scoreAtArm: frozenScore ?? scoreAtArm, datum: datum
        )
        let content = ActivityContent(
            state: conditions,
            staleDate: ArmWindowUseCase.staleDate(opensAt: activity.opensAt, end: activity.end, now: .now)
        )

        do {
            if #available(iOS 26.0, *), let later {
                _ = try Activity.request(
                    attributes: attributes, content: content, pushType: nil, style: .standard,
                    alertConfiguration: AlertConfiguration(
                        title: LocalizedStringResource(stringLiteral: later.alert.title),
                        body: LocalizedStringResource(stringLiteral: later.alert.body),
                        sound: .named("silence.caf")
                    ),
                    start: later.at
                )
            } else {
                // V1 updates locally; no APNs server (§8)
                _ = try Activity.request(attributes: attributes, content: content, pushType: nil)
            }
        } catch {
            // AC6: the CALLER decides this is not a failed arm. This layer's job
            // is to name why, not to soften it.
            throw AppError.liveActivityUnavailable(reason: "\(error)")
        }
        record.save(windowId: windowId, startsAt: later?.at ?? .now)

        for existing in Activity<TideWindowActivityAttributes>.activities where waiting.contains(existing.id) {
            await existing.end(nil, dismissalPolicy: .immediate)
        }
    }

    func isScheduled(windowId: UUID) async -> Bool {
        Activity<TideWindowActivityAttributes>.activities.contains {
            $0.attributes.windowId == windowId && $0.isWaiting
        }
    }

    func wasShown(windowId: UUID, now: Date) async -> Bool {
        record.wasShown(windowId: windowId, now: now)
    }

    static func attributes(
        windowId: UUID, spotName: String, activity: ActivityWindow, scoreAtArm: Int, datum: String
    ) -> TideWindowActivityAttributes {
        TideWindowActivityAttributes(
            windowId: windowId,
            spotName: spotName,
            // The WINDOW's span, not the Activity's. The countdown is to the
            // thing the user is driving to, not to their own lead time.
            windowStart: activity.opensAt,
            windowEnd: activity.end,
            scoreAtArm: scoreAtArm,
            datum: datum
        )
    }

    func conditions(windowId: UUID) async -> TideWindowActivityAttributes.ContentState? {
        Activity<TideWindowActivityAttributes>.activities.first {
            $0.attributes.windowId == windowId
                && ($0.activityState == .active || $0.activityState == .stale || $0.isWaiting)
        }?.content.state
    }

    func update(windowId: UUID, conditions: TideWindowActivityAttributes.ContentState) async {
        for activity in Activity<TideWindowActivityAttributes>.activities
        where activity.attributes.windowId == windowId {
            let staleDate = ArmWindowUseCase.staleDate(
                opensAt: activity.attributes.windowStart, end: activity.attributes.windowEnd, now: .now
            )
            await activity.update(.init(state: conditions, staleDate: staleDate))
        }
    }

    /// R-3.1.2. `immediately` is the disarm path; otherwise the Activity lingers
    /// 15 minutes past the window end so the final state is briefly readable.
    func end(windowId: UUID, immediately: Bool) async {
        for activity in Activity<TideWindowActivityAttributes>.activities
        where activity.attributes.windowId == windowId {
            let policy: ActivityUIDismissalPolicy = immediately
                ? .immediate
                : .after(activity.attributes.windowEnd.addingTimeInterval(ArmWindowUseCase.dismissalTail))
            await activity.end(nil, dismissalPolicy: policy)
        }
    }

    func runningActivityWindowIds() async -> [UUID] {
        Activity<TideWindowActivityAttributes>.activities.map(\.attributes.windowId)
    }
}

private extension Activity {
    /// Accepted by the system, not started yet.
    var isWaiting: Bool {
        if #available(iOS 26.0, *) { activityState == .pending } else { false }
    }
}

/// The last Activity asked for. Without it, one the user swiped away would come
/// back every time they open the app.
struct LiveActivityRecord: @unchecked Sendable {
    // `UserDefaults` is documented as thread-safe.
    private let defaults: UserDefaults
    private static let windowKey = "liveActivity.windowId"
    private static let startKey = "liveActivity.startsAt"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func save(windowId: UUID, startsAt: Date) {
        defaults.set(windowId.uuidString, forKey: Self.windowKey)
        defaults.set(startsAt.timeIntervalSince1970, forKey: Self.startKey)
    }

    func wasShown(windowId: UUID, now: Date) -> Bool {
        defaults.string(forKey: Self.windowKey) == windowId.uuidString
            && defaults.double(forKey: Self.startKey) <= now.timeIntervalSince1970
    }
}
