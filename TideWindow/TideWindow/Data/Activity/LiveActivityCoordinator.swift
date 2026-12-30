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

    func start(
        windowId: UUID, spotName: String, activity: ActivityWindow,
        scoreAtArm: Int, datum: String
    ) async throws {
        // R-3.1.1's post-condition is EXACTLY ONE Activity. Requesting a second
        // while one is live is how two countdowns end up on the Lock Screen, so
        // the invariant is enforced here as well as in the ViewModel — this is
        // the last place before the system, and the ViewModel is not the only
        // possible caller.
        for existing in Activity<TideWindowActivityAttributes>.activities {
            await existing.end(nil, dismissalPolicy: .immediate)
        }

        let attributes = Self.attributes(
            windowId: windowId, spotName: spotName, activity: activity,
            scoreAtArm: scoreAtArm, datum: datum
        )

        do {
            _ = try Activity.request(
                attributes: attributes,
                // The countdown must not wait for NOAA or the forecast. What they
                // say follows in `update`.
                content: .init(state: .init(), staleDate: activity.staleDate),
                pushType: nil          // V1 updates locally; no APNs server (§8)
            )
        } catch {
            // AC6: the CALLER decides this is not a failed arm. This layer's job
            // is to name why, not to soften it.
            throw AppError.liveActivityUnavailable(reason: "\(error)")
        }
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
            $0.attributes.windowId == windowId && ($0.activityState == .active || $0.activityState == .stale)
        }?.content.state
    }

    func update(windowId: UUID, conditions: TideWindowActivityAttributes.ContentState) async {
        for activity in Activity<TideWindowActivityAttributes>.activities
        where activity.attributes.windowId == windowId {
            await activity.update(.init(state: conditions, staleDate: activity.content.staleDate))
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
