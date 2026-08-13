//
//  TideWindowActivityAttributes.swift
//  TideWindow  ·  SHARED with the TideWindowWidget extension
//
//  Compiled into BOTH targets. It therefore imports Foundation and ActivityKit
//  and NOTHING ELSE — no AppTheme, no Domain types, no repositories. The widget
//  extension is a separate process with its own binary, so anything referenced
//  here has to be duplicated into it, and a `Spot` reference would drag the
//  SwiftData stack into a Lock Screen presentation.
//
//  AC8 leans on this directly: "the Activity's `ContentState` remains valid
//  because it holds only value types already computed (no image, no large
//  payload)". Everything below is a `String`, `Double`, `Int` or `Date`.
//

import Foundation
import ActivityKit

struct TideWindowActivityAttributes: ActivityAttributes {

    /// The parts that change while the Activity is alive.
    ///
    /// Deliberately NOT the countdown: §12 specifies
    /// `Text(timerInterval:countsDown:)`, which the SYSTEM ticks from the two
    /// dates in the static attributes. Pushing a new ContentState every second
    /// to move a number would be a background-update budget spent on something
    /// the OS does for free — and AC12 additionally needs the system's own bidi
    /// and locale-numeral handling for the `ar` case.
    struct ContentState: Codable, Hashable {
        /// Metres above the station datum, at the moment of the update.
        var tideHeightMeters: Double
        /// Knots. Already converted, because the extension has no scoring code.
        var gustKnots: Int
        var windFromCompass: String
        /// R-2.5.2: drives the `colorWarning` stale marker in the presentation.
        var isStale: Bool
        /// AC2: shown WITH the stale marker, so the user can see how old the
        /// number is rather than being told only that it is old.
        var fetchedAt: Date
    }

    // MARK: - Static for the life of the Activity

    /// §17.3: the Lock Screen tap opens `tidewindow://window/{id}`, which
    /// HIG-03 requires to land on content rather than a tab root.
    var windowId: UUID
    var spotName: String

    /// The window itself — NOT the Activity's lifetime. The Activity may start
    /// later than `windowStart` once R-3.1.1's eight-hour cap has bitten, but
    /// the countdown must always count to the WINDOW, which is the thing the
    /// user is driving to.
    var windowStart: Date
    var windowEnd: Date

    /// The score at arm time, frozen. It is not recomputed while the Activity
    /// runs: a number that silently changed on the Lock Screen would undermine
    /// the decision the user already made on it.
    var scoreAtArm: Int

    /// "MLLW", or "LWD" on the Great Lakes. R-1.2.2 and AP-05: a height is
    /// never displayed without its datum, and that rule does not stop at the
    /// app's edge.
    var datum: String
}
