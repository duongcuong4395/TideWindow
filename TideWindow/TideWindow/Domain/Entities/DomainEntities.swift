//
//  DomainEntities.swift
//  TideWindow
//
//  Domain layer — Foundation only. No SwiftUI, no SwiftData.
//
//  These are pure value types. The `@Model` classes in Data/Persistence are
//  SEPARATE persistence types that map to and from these, which is what lets
//  `ScoringUseCase` be a pure function testable without a ModelContainer (PRD §8).
//  Duplication between the two is intentional and load-bearing, not an oversight.
//

import Foundation

/// A place the user actually goes, bound to a CO-OPS station.
///
/// `latitude`/`longitude` are PII-sensitive (§20.2). They are never logged,
/// never indexed in Spotlight, and never carried in an analytics event at any
/// precision.
struct Spot: Identifiable, Equatable, Sendable {
    let id: UUID
    var name: String
    var latitude: Double
    var longitude: Double
    var status: SpotStatus
    var createdAt: Date
    var updatedAt: Date
    var sortIndex: Int
    var stationId: String?

    /// R-1.1.2 — MET Norway rejects a coordinate carrying more than 4 decimals
    /// with HTTP 403, and a fake or over-precise request is a TOS breach. The
    /// truncation is derived here so no call site can forget it, and it is
    /// re-enforced in the request builder.
    var forecastLatitude: Double { (latitude * 10_000).rounded() / 10_000 }
    var forecastLongitude: Double { (longitude * 10_000).rounded() / 10_000 }
}

/// A NOAA CO-OPS prediction station. Public data — safe to log.
struct Station: Identifiable, Equatable, Sendable {
    /// CO-OPS 7-character station ID.
    let id: String
    var name: String
    var latitude: Double
    var longitude: Double
    var stationType: StationType
    /// "MLLW", or "LWD" for Great Lakes stations. Never hardcoded at a display
    /// site — the shown datum always follows this stored value (R-1.2.2).
    var datum: String
    var timeZoneIdentifier: String
    var lastMetadataFetch: Date

    var supportsContinuousPredictions: Bool { stationType == .harmonic }

    /// Whether this station came straight from the bundled snapshot and has
    /// never been refreshed from CO-OPS.
    ///
    /// `BundledStationIndex` sets `.distantPast` deliberately — a bundled
    /// record was never "fetched" — and formatting that date renders
    /// "1 Jan 1 at 07:06", which the Provenance capture showed verbatim. A
    /// nonsense date is worse than no date: it looks like corruption on the
    /// one screen whose entire job is making the data trustworthy.
    var isFromBundledSnapshot: Bool {
        lastMetadataFetch < Date(timeIntervalSince1970: 0)
    }
}

/// One published high or low. Heights are canonically metres above the datum.
struct TideExtreme: Identifiable, Equatable, Codable, Sendable {
    let id: UUID
    var timestamp: Date
    var heightMeters: Double
    var kind: ExtremeKind
    var datum: String
    var fetchedAt: Date
}

/// The user's encoded local knowledge — the thing the product actually sells.
struct WindowRule: Identifiable, Equatable, Sendable {
    let id: UUID
    var name: String
    /// `nil` for a user-authored rule; a preset key otherwise.
    var presetKey: String?
    var stagePhase: StagePhase
    var stageFractionMin: Double
    var stageFractionMax: Double
    var heightMinMeters: Double?
    var heightMaxMeters: Double?
    var gustComfortKnots: Double
    /// Must exceed `gustComfortKnots`. At or above this the verdict is `.skip`
    /// outright, whatever the score (R-2.2.2) — a window you cannot stand up in
    /// is not a marginal window.
    var gustCutoffKnots: Double
    var preferredBearingDegrees: Double?
    var bearingArcDegrees: Double
    var cloudMaxPercent: Double
    var lightPreference: LightPreference
    /// Pro-gated (R-4.1.1). Retained read-only on downgrade, never deleted.
    var isCustom: Bool
}

/// A candidate span derived from two consecutive extremes, then scored.
///
/// Naming note: this shadows the module name (`TideWindow`). That is the PRD's
/// vocabulary and worth keeping; it is legal Swift, and module-qualified
/// references are not used inside the app target.
struct TideWindow: Identifiable, Equatable, Sendable {
    let id: UUID
    var spotId: UUID
    var startAt: Date
    var endAt: Date
    var midHeightMeters: Double
    var score: Int
    var verdict: Verdict
    var confidence: WindowConfidence
    var status: WindowStatus
    var tideFactor: Double
    var windFactor: Double
    var conditionFactor: Double
    /// Generated, <= 90 characters, localized.
    var rationale: String
    var scoredAt: Date
    /// The score the user committed to. `score` moves on with every refresh.
    var scoreAtArm: Int? = nil

    var duration: TimeInterval { endAt.timeIntervalSince(startAt) }

    /// The tide is in it at this moment.
    func isOpen(at now: Date) -> Bool { startAt <= now && now < endAt }

    /// The same window made again. Ids differ: each derivation mints new ones.
    /// To the second, as the store matches them.
    func isSameSpan(as other: TideWindow) -> Bool {
        spotId == other.spotId
            && startAt.timeIntervalSince1970.rounded() == other.startAt.timeIntervalSince1970.rounded()
            && endAt.timeIntervalSince1970.rounded() == other.endAt.timeIntervalSince1970.rounded()
    }

    /// MET Norway's step from about the third day on. Before that it is hourly.
    static let widestForecastStep: TimeInterval = 6 * 3600

    /// What to ask the forecast for: this window, and one step either side.
    var forecastSpan: DateInterval {
        DateInterval(
            start: startAt.addingTimeInterval(-Self.widestForecastStep),
            end: endAt.addingTimeInterval(Self.widestForecastStep)
        )
    }

    /// The samples that describe this window. Scoring and the text that
    /// explains a score both read these, so they cannot describe different wind.
    ///
    /// The ones inside it, or the one on each side when it falls between two
    /// forecast times. Never one side alone: that is past the end of the
    /// forecast, and there the honest answer is that there is no wind data.
    ///
    /// Estimated when it falls between two times, or when a gust is missing:
    /// the rules are written in gusts, and sustained wind says less than that.
    func forecast(
        from samples: [ForecastSample]
    ) -> (samples: [ForecastSample], isEstimated: Bool) {
        let inside = samples.filter { sample in
            guard sample.validAt <= endAt else { return false }
            if let validUntil = sample.validUntil { return validUntil > startAt }
            return sample.validAt >= startAt
        }
        guard inside.isEmpty else {
            return (inside, inside.contains { $0.windGustMps == nil })
        }

        guard let before = samples.filter({ $0.validAt < startAt }).max(by: { $0.validAt < $1.validAt }),
              let after = samples.filter({ $0.validAt > endAt }).min(by: { $0.validAt < $1.validAt }),
              after.validAt.timeIntervalSince(before.validAt) <= Self.widestForecastStep
        else { return ([], false) }
        return ([before, after], true)
    }

    /// R-2.1.1 step 5 — anything shorter is discarded during derivation.
    /// 1800 s is inclusive.
    static let minimumDuration: TimeInterval = 1800
}

/// One MET Norway sample. `windGustMps` is genuinely optional: the service omits
/// gust at some steps, and R-2.2.1 falls back to `windSpeedMps` rather than
/// substituting a typical value.
struct ForecastSample: Identifiable, Equatable, Sendable {
    let id: UUID
    var validAt: Date
    var windSpeedMps: Double
    var windGustMps: Double?
    var windFromDegrees: Double
    var cloudAreaFractionPercent: Double
    var airTemperatureCelsius: Double?
    /// From the HTTP `Expires` header. Honouring it is a TOS obligation, not an
    /// optimisation (R-2.5.1).
    var expiresAt: Date
    var fetchedAt: Date
    /// Set when the values hold for a span starting at `validAt`, as the
    /// National Weather Service publishes them. Nil when they describe an instant.
    var validUntil: Date?

    /// The gust, or sustained wind from a source that has no gusts.
    var peakWindMps: Double { windGustMps ?? windSpeedMps }
}

/// Parking, ramps and paths near a spot, from OpenStreetMap via Overpass.
/// Coordinates are co-located with a private spot, so they are encrypted and
/// never logged (§20.2).
struct AccessPoint: Identifiable, Equatable, Codable, Sendable {
    /// OSM element identity, e.g. "node/1234567".
    let id: String
    var kind: AccessKind
    var name: String?
    var latitude: Double
    var longitude: Double
    var distanceMeters: Double
    /// ODbL requires this to be displayed wherever the data is (R-4.2.1).
    var attribution: String
    var fetchedAt: Date
}

/// The user's own record of how a window actually went. Feeds the North Star
/// numerator and rule refinement; retained indefinitely (R-4.2.2).
struct WindowOutcome: Identifiable, Equatable, Sendable {
    let id: UUID
    var windowId: UUID
    var respondedAt: Date
    var attended: Bool
    /// `nil` when the user did not attend.
    var assessment: Assessment?
    /// Immutable snapshot taken at arm time, for calibrating the formula.
    var scoreAtArm: Int
}

struct UserSettings: Identifiable, Equatable, Sendable {
    let id: UUID
    var unitSystem: UnitSystem
    var armLeadMinutes: Int
    var horizonDays: Int
    var hasCompletedOnboarding: Bool
    /// Opt-IN, default false. With this off no event leaves the device (§21).
    var analyticsOptIn: Bool
    var lastEntitlementCheck: Date
}
