//
//  AppDataStore.swift
//  TideWindow
//
//  TASK_5.2 — "the list didn't refresh after I edited the item", made
//  impossible.
//
//  Deliberately NOT a second copy of the data. The repositories remain the only
//  source of truth; this holds REVISIONS. A screen observes the revision for
//  what it displays and re-asks the repository when it changes.
//
//  Caching the entities here instead would create exactly the second source of
//  truth this task forbids: two places holding `[Spot]`, disagreeing the moment
//  one of them missed an update.
//
//  Why it is needed at all: nothing in the app observed a sheet dismissing.
//  Adding a spot, saving a rule and arming a window all mutate data that OTHER
//  screens are already showing, and none of them found out.
//

import Foundation
import Observation

@Observable
@MainActor
final class AppDataStore {

    /// Bumped when a spot is added, renamed, re-bound, archived or deleted.
    private(set) var spotsRevision = 0

    /// Bumped when windows are derived, rescored, armed, disarmed or voided.
    private(set) var windowsRevision = 0

    /// Bumped when new scores have been written to the store. A saved rule bumps
    /// `windowsRevision` at once, but its scores exist only once the Windows list
    /// has worked them out, and a screen that re-reads before then gets the old
    /// ones. The list itself must not observe this, or it would refresh forever.
    private(set) var savedScoresRevision = 0

    /// Bumped when a rule is saved. Rules change SCORES, so a rule edit must
    /// also invalidate windows — the two are not independent, and letting a
    /// caller remember that is how one of them gets forgotten.
    private(set) var rulesRevision = 0

    /// The widget is another process and observes nothing here. It has to be told.
    @ObservationIgnored var onChange: () -> Void = {}

    func spotsDidChange() {
        defer { onChange() }
        spotsRevision &+= 1
        // A spot's station binding changes its windows (R-2.1.1 re-run).
        windowsRevision &+= 1
    }

    func windowsDidChange() {
        defer { onChange() }
        windowsRevision &+= 1
    }

    func scoresWereSaved() {
        defer { onChange() }
        savedScoresRevision &+= 1
    }

    func rulesDidChange() {
        defer { onChange() }
        rulesRevision &+= 1
        // R-2.2.1: the rule IS the scoring input. A rule that changed without
        // invalidating windows leaves the list showing scores computed against
        // thresholds the user has since edited.
        windowsRevision &+= 1
    }
}
