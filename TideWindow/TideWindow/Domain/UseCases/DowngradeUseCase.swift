//
//  DowngradeUseCase.swift
//  TideWindow
//
//  E04-F02 AC4 · R-4.1.1 · R-4.1.3.
//
//  "On expiry, all but the 3 most recent spots are ARCHIVED and no user data is
//  deleted; a unit test asserts row counts before and after are equal."
//
//  Pure, and separated from anything that can write, because this is the one
//  operation in the app that runs WITHOUT the user asking, on data they paid to
//  keep, at the moment they stopped paying. Deleting here rather than archiving
//  would destroy a user's spots as a side effect of a lapsed card — the single
//  worst thing this app could do.
//

import Foundation

enum DowngradeUseCase {

    /// What a downgrade would change. Returned rather than applied, so the
    /// caller can assert on it and so nothing here can touch a store.
    struct Plan: Equatable, Sendable {
        /// Kept `.active`. Never more than `EntitlementLimits.freeSpotCap`.
        let retained: [UUID]
        /// Moved to `.archived`. §9.2: archived is REVERSIBLE — resubscribing
        /// restores them, which is only true because nothing was deleted.
        let archived: [UUID]

        /// AC4's assertion, expressed on the plan itself.
        var total: Int { retained.count + archived.count }
    }

    /// - Parameter spots: every non-archived spot the user holds.
    ///
    /// "The 3 most recent" is by `createdAt`, not by `sortIndex`: sort order is
    /// a display preference the user can rearrange, and a downgrade must not
    /// depend on which order they happened to leave their list in.
    static func plan(
        for spots: [Spot],
        cap: Int = EntitlementLimits.freeSpotCap
    ) -> Plan {
        let active = spots.filter { $0.status == .active }
        let byRecency = active.sorted { lhs, rhs in
            if lhs.createdAt != rhs.createdAt { return lhs.createdAt > rhs.createdAt }
            // Total order, so a downgrade is deterministic. Two spots added in
            // the same second must not archive a different one on each run.
            return lhs.id.uuidString > rhs.id.uuidString
        }

        return Plan(
            retained: byRecency.prefix(cap).map(\.id),
            archived: byRecency.dropFirst(cap).map(\.id)
        )
    }

    /// R-4.1.1 in the other direction: a `.free` user who resubscribes gets
    /// everything back, because nothing was ever removed.
    static func restorePlan(for spots: [Spot]) -> [UUID] {
        spots.filter { $0.status == .archived }.map(\.id)
    }
}
