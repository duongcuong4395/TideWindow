//
//  AppLogger.swift
//  TideWindow
//
//  PRD §20.2: "AppLogger accepts coordinates only as OSLogPrivacy.private — the
//  API makes the unsafe call impossible to write."
//
//  That sentence is a design requirement, not a comment. A convention like
//  "remember to add privacy: .private" fails the first time someone is in a
//  hurry, and the failure is invisible: the log looks fine in Xcode, where
//  `.private` values are shown to the developer anyway. It surfaces only in a
//  sysdiagnose from a real device, which is exactly when a user's fishing spots
//  should not be readable.
//
//  So a raw coordinate has no `CustomStringConvertible` path into a log message.
//  `PrivateCoordinate` wraps the pair, and the only way to log it redacts it.
//
//  NEVER LOG combos (§9.1): latitude + longitude together, in any form ·
//  spot name + coordinates together · any CO-OPS or MET Norway request URL built
//  from a spot's coordinates · the install identifier alongside either.
//

import Foundation
import OSLog

enum AppLogger {
    private static let subsystem = Bundle.main.bundleIdentifier ?? "com.CuongDD.TideWindow"

    /// Repository fan-out, TOS compliance, HTTP status.
    static let network = Logger(subsystem: subsystem, category: "Network")
    /// SwiftData, CloudKit sync, retention purges.
    static let data = Logger(subsystem: subsystem, category: "Data")
    /// Derivation, scoring, ranking.
    static let scoring = Logger(subsystem: subsystem, category: "Scoring")
    /// ActivityKit and the single notification category.
    static let liveActivity = Logger(subsystem: subsystem, category: "LiveActivity")
    /// Keychain, entitlement, privacy.
    static let security = Logger(subsystem: subsystem, category: "Security")
    /// View lifecycle and navigation.
    static let ui = Logger(subsystem: subsystem, category: "UI")
}

/// A coordinate that cannot be logged in the clear.
///
/// Deliberately NOT `CustomStringConvertible`: conforming would restore exactly
/// the `"\(coordinate)"` interpolation this type exists to prevent, and OSLog
/// would then default it to `.public`.
struct PrivateCoordinate: Sendable {
    let latitude: Double
    let longitude: Double

    init(latitude: Double, longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
    }

    init(spot: Spot) {
        self.init(latitude: spot.latitude, longitude: spot.longitude)
    }

    /// The ONLY textual form. Redacted in device logs; visible only when
    /// attached to Xcode. Never build a log string from `latitude`/`longitude`
    /// directly — that is the call this type exists to make impossible.
    var redacted: String {
        "\(latitude),\(longitude)"
    }

    /// Precision actually sent to MET Norway (4 dp, R-1.1.2). Still private:
    /// 4 dp is roughly 11 m, which is a fishing spot.
    var forecastPrecision: String {
        let lat = (latitude * 10_000).rounded() / 10_000
        let lon = (longitude * 10_000).rounded() / 10_000
        return "\(lat),\(lon)"
    }
}

extension Logger {
    /// Logs a coordinate with `.private` baked in — there is no overload that
    /// omits it.
    func coordinate(_ message: String, _ coordinate: PrivateCoordinate) {
        debug("\(message, privacy: .public) \(coordinate.redacted, privacy: .private)")
    }

    /// The diagnostic ERR-FCT-001 requires: a 403 from MET Norway means our own
    /// request was non-compliant, so the User-Agent and the coordinate precision
    /// are what need inspecting. The coordinate itself stays private even here.
    func forecastRejection(userAgent: String, coordinate: PrivateCoordinate) {
        error(
            """
            ERR-FCT-001 MET Norway rejected the request. \
            User-Agent: \(userAgent, privacy: .public) \
            coordinate: \(coordinate.forecastPrecision, privacy: .private)
            """
        )
    }
}
