//
//  DomainTypes.swift
//  TideWindow
//
//  Domain layer — Foundation only. No SwiftUI, no SwiftData.
//  The value types from PRD §9.1 / §10.1, verbatim.
//

import Foundation

// MARK: - Spot

enum SpotStatus: String, Codable, CaseIterable, Sendable {
    case draft, unbound, active, archived
}

// MARK: - Station

enum StationType: String, Codable, Sendable {
    /// Publishes continuous predictions; supports `interval=6`.
    case harmonic
    /// High/low extremes only. The curve is interpolated for display and
    /// labelled as such (R-1.2.1).
    case subordinate
}

enum ExtremeKind: String, Codable, Sendable {
    case high, low
}

// MARK: - Rules

enum StagePhase: String, Codable, CaseIterable, Sendable {
    case rising, falling, highSlack, lowSlack

    /// §5.6 bridge: the user's vocabulary, not ours. The rationale row says
    /// "Falling tide, gust 9 kt from NW", never "stage fraction 0.6-1.0" —
    /// §0.5.4 names that translation as the thing that makes the score
    /// trustworthy rather than opaque.
    var localizedDescription: String {
        switch self {
        case .rising:    return String(localized: "stage.rising")
        case .falling:   return String(localized: "stage.falling")
        case .highSlack: return String(localized: "stage.high_slack")
        case .lowSlack:  return String(localized: "stage.low_slack")
        }
    }
}

enum LightPreference: String, Codable, CaseIterable, Sendable {
    case day, night, any
    /// Sunrise to three hours after. Unlike the others this is a requirement,
    /// not a preference: a window outside it is not merely worse, it is not
    /// the window the user asked for.
    case dawn

    /// Same §5.6 bridge as `StagePhase.localizedDescription`: the factor
    /// breakdown and the rule editor both say "daylight", never "day".
    var localizedDescription: String {
        switch self {
        case .day:   return String(localized: "light.day")
        case .night: return String(localized: "light.night")
        case .any:   return String(localized: "light.any")
        case .dawn:  return String(localized: "light.dawn")
        }
    }
}

// MARK: - Windows

enum WindowStatus: String, Codable, Sendable {
    case derived, scored, armed, running, completed, expired, voided

    /// §9.2: no transitions out. Rows older than 30 days are purged (R-4.2.2).
    var isTerminal: Bool {
        switch self {
        case .completed, .expired, .voided: return true
        case .derived, .scored, .armed, .running: return false
        }
    }
}

enum Verdict: String, Codable, Sendable {
    case go, marginal, skip

    /// VoiceOver reads this. The visual encoding — weight, position and length
    /// on a shared track — has no audible equivalent, so a row that announced
    /// only its name and times would hide the answer from the users §19 is
    /// written for.
    var localizedDescription: String {
        switch self {
        case .go:       return String(localized: "verdict.go")
        case .marginal: return String(localized: "verdict.marginal")
        case .skip:     return String(localized: "verdict.skip")
        }
    }
}

enum WindowConfidence: String, Codable, Sendable {
    /// Tide and forecast both present and fresh.
    case full
    /// No forecast overlapped the window (R-2.2.3). Score is capped at 50, so a
    /// tide-only window can never reach the `.go` band.
    case tideOnly
    /// There is wind data, but no gusts, or no forecast time inside the window.
    /// Scored from what there is and scaled to stay below the `.go` band.
    case estimated
    /// Forecast older than 3 h (R-2.5.2). Past 12 h the verdict re-caps at
    /// `.marginal`.
    /// R-2.5.2: forecast older than 3 h. The banner shows; the verdict is NOT
    /// re-capped yet.
    case stale
    /// R-2.5.2: older than 12 h. NOW the verdict re-caps at `.marginal`.
    ///
    /// A separate case rather than a duration compared at each call site: the
    /// first implementation had one `.stale` case and re-capped on it, so every
    /// window between 3 h and 12 h was reported `.marginal` when it was
    /// genuinely `.go` — nine hours of under-reporting on a product whose whole
    /// claim is that the verdict is trustworthy.
    case veryStale
}

// MARK: - Access

enum AccessKind: String, Codable, Sendable {
    case parking, slipway, pier, footpath

    var localizedDescription: String {
        switch self {
        case .parking:  return String(localized: "access.kind.parking")
        case .slipway:  return String(localized: "access.kind.slipway")
        case .pier:     return String(localized: "access.kind.pier")
        case .footpath: return String(localized: "access.kind.footpath")
        }
    }

    /// SF Symbols, named explicitly rather than chosen at render time.
    var symbolName: String {
        switch self {
        case .parking:  return "parkingsign"
        case .slipway:  return "arrow.down.right.and.arrow.up.left"
        case .pier:     return "road.lanes"
        case .footpath: return "figure.walk"
        }
    }
}

// MARK: - Outcome

enum Assessment: String, Codable, Sendable {
    case betterThanScored, asScored, worseThanScored
}

// MARK: - Settings

enum UnitSystem: String, Codable, CaseIterable, Sendable {
    case metric, imperial
}

/// Subscription state. Cached in the Keychain and re-verified at most daily;
/// when StoreKit is unreachable the last cached value stands, and `.free` is the
/// floor if none was ever cached (R-4.1.1).
enum Entitlement: String, Codable, Sendable {
    case free, pro
}

// MARK: - Time zones

extension TimeZone {
    /// PRD §20.6. Times are the station's. Where the phone's clock reads
    /// something else, a time without its zone would pass for the phone's own.
    ///
    /// By what the clocks read, not by name: New York and Nassau agree.
    func naming(
        _ time: String, at date: Date, device: TimeZone = .autoupdatingCurrent
    ) -> String {
        guard secondsFromGMT(for: date) != device.secondsFromGMT(for: date) else { return time }
        // American English knows the zones nearly every station is in by name.
        // Most other regions write "GMT-8" for the "PST" on a local tide table.
        var name = Date.FormatStyle(locale: Locale(identifier: "en_US")).timeZone(.specificName(.short))
        name.timeZone = self
        return "\(time) \(date.formatted(name))"
    }
}
