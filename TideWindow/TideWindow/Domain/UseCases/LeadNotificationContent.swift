//
//  LeadNotificationContent.swift
//  TideWindow
//
//  E03-F03 AC3 · AC5. R-3.2.1 · AP-06.
//
//  The copy is built HERE, as plain strings, so AC3 ("final copy, no
//  placeholders") and AC5 ("no marketing, upsell, or re-engagement copy of any
//  kind") are properties a test can assert. Built inside an
//  `UNMutableNotificationContent` they would be observable only by scheduling a
//  real notification and reading it back out of the system.
//
//  AP-06 is why that is worth a file: the user is being asked to trust an alert
//  enough to drive forty minutes on it, and §7.2 classes a second notification
//  type as a P0 defect rather than a feature request. One "Come back and see
//  what's new!" permanently reclassifies every alert this app sends as noise.
//

import Foundation

struct LeadNotification: Equatable, Sendable {
    let title: String
    let body: String
    let windowId: UUID
    let spotId: UUID
}

enum LeadNotificationContent {

    /// AC3's exact shape:
    ///   title — "Opens in [N] min · [Spot name]"
    ///   body  — "Score [S] · [tide stage], gust [G] kt [direction]"
    ///
    /// The time comes first: the Lock Screen cuts a long title at its end, and
    /// the user can do without the end of a spot's name but not without the
    /// minutes.
    ///
    /// The body's second clause is `window.rationale`, which the scoring engine
    /// already generates in precisely that form (`windows.rationale.format`)
    /// and stores on the window. Re-deriving stage, gust and bearing here would
    /// mean two places computing the same sentence from different inputs — and
    /// the notification is the copy the user reads when they are not looking at
    /// the app to compare it against.
    ///
    /// It also means a `.tideOnly` window degrades correctly with no branch:
    /// its rationale already says so.
    static func make(
        spotName: String,
        spotId: UUID,
        window: TideWindow,
        fireAt: Date
    ) -> LeadNotification {
        // Rounded, not truncated: firing at 29 min 40 s should say 30. The user
        // reads this as "how long have I got", not as a countdown.
        let minutes = max(0, Int((window.startAt.timeIntervalSince(fireAt) / 60).rounded()))

        return LeadNotification(
            title: String(
                format: String(localized: "notification.lead.title.format"),
                spotName, minutes
            ),
            body: String(
                format: String(localized: "notification.lead.body.format"),
                window.score, window.rationale
            ),
            windowId: window.id,
            spotId: window.spotId
        )
    }
}
