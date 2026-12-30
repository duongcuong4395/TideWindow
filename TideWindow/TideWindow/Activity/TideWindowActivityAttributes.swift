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

    /// The parts that change while the Activity is alive. Not the countdowns:
    /// the system ticks those from the dates below.
    ///
    /// The app can only push while it is open, and this may be read hours later.
    /// So every value here describes the WINDOW, which stays true, and none
    /// describes "now", which would be wrong within minutes (G8).
    struct ContentState: Codable, Hashable {
        /// Above the station datum, when the window opens and when it closes.
        /// Nil until the tide table has answered.
        var heightAtOpenMeters: Double?
        var heightAtCloseMeters: Double?
        /// The strongest in the window, as on its row in the app. Nil when no
        /// forecast covers it.
        var wind: Wind?

        struct Wind: Codable, Hashable {
            /// Already converted, because the extension has no scoring code.
            var knots: Int
            var fromCompass: String
            /// False when the source has no gusts and this is sustained wind.
            var isGust: Bool
            /// Always shown: nothing can mark the forecast as old while the app
            /// is closed, so the user is given its age from the start.
            var fetchedAt: Date
            /// R-2.5.2, as of the last push.
            var isStale: Bool
        }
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
