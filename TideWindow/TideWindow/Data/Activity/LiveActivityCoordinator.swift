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

        let attributes = TideWindowActivityAttributes(
            windowId: windowId,
            spotName: spotName,
            // The WINDOW's span, not the Activity's. The countdown counts to the
            // thing the user is driving to, even when the eight-hour cap made
            // the Activity start later than their lead time asked for.
            windowStart: activity.start,
            windowEnd: activity.end,
            scoreAtArm: scoreAtArm,
            datum: datum
        )

        let initialState = TideWindowActivityAttributes.ContentState(
            tideHeightMeters: 0,
            gustKnots: 0,
            windFromCompass: "",
            isStale: false,
            fetchedAt: Date()
        )

        do {
            _ = try Activity.request(
                attributes: attributes,
                content: .init(state: initialState, staleDate: activity.staleDate),
                pushType: nil          // V1 updates locally; no APNs server (§8)
            )
        } catch {
            // AC6: the CALLER decides this is not a failed arm. This layer's job
            // is to name why, not to soften it.
            throw AppError.liveActivityUnavailable(reason: "\(error)")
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
