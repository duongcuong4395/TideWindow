//
//  AppError.swift
//  TideWindow
//
//  The complete error taxonomy — PRD §9.4, all 17 codes. There is no generic
//  `Error` anywhere in this app.
//
//  Three third-party services with three distinct failure modes, each needing a
//  different recovery, is why this is exhaustive rather than a handful of cases
//  plus `.unknown`. Every case below maps to a row in §9.4 that names the user
//  message, the recovery surface and the log level.
//
//  Copy note: `errorDescription` uses `String(localized:)` keys, never literal
//  English. The catalog entries land in TASK_3.7; the keys are authoritative here.
//

import Foundation

enum AppError: LocalizedError, Equatable {

    // MARK: Network — ERR-NET
    /// ERR-NET-001 · `NWPath.status != .satisfied` · log INFO
    case networkUnavailable
    /// ERR-NET-002 · a request exceeded its 4 s budget · log WARN
    case requestTimedOut(service: String)

    // MARK: Tide predictions — ERR-TID
    /// ERR-TID-001 · CO-OPS returned an error body or HTTP >= 400 · log ERROR
    case predictionsUnavailable(stationId: String)
    /// ERR-TID-002 · gap > 16 h between consecutive extremes (R-2.1.1) · log WARN
    case predictionGap(stationId: String, from: Date, to: Date)
    /// ERR-TID-003 · requested span exceeds a documented CO-OPS limit · log WARN
    case predictionHorizonExceeded(maximumDays: Int)

    // MARK: Geography — ERR-GEO
    /// ERR-GEO-001 · no prediction station within 40 km (R-1.1.1) · log WARN
    case noStationInRange(kilometers: Int)
    /// ERR-GEO-002 · location permission denied or restricted · log INFO
    case locationPermissionDenied

    // MARK: Forecast — ERR-FCT
    /// ERR-FCT-001 · MET Norway returned HTTP 403 · log ERROR
    ///
    /// A 403 from this service means OUR request was non-compliant — a missing
    /// or generic User-Agent, or a coordinate carrying more than 4 decimals. It
    /// is a TOS incident, not a transient failure, which is why it is never
    /// retried (§20.5) and why the diagnostic logs the outbound User-Agent and
    /// the coordinate decimal count.
    case forecastRejected(reason: String)
    /// ERR-FCT-002 · HTTP 429, or no samples overlap the window · log WARN
    case forecastUnavailable

    // MARK: Access points — ERR-OSM
    /// ERR-OSM-001 · Overpass rate-limited, timed out, or returned a runtime
    /// error · log INFO. Never on the critical path: this degrades one section
    /// of Spot Detail and nothing else.
    case accessPointsUnavailable

    // MARK: Validation — ERR-VAL
    /// ERR-VAL-001 · required field empty or out of range · log INFO
    case validationFailed(field: String, reason: String)

    // MARK: Live Activity — ERR-LIV
    /// ERR-LIV-001 · Activities disabled, or `Activity.request` threw · log WARN.
    /// Informational, NOT a failed arm: the window still arms and the lead
    /// notification still schedules.
    case liveActivityUnavailable(reason: String)
    /// ERR-LIV-002 · user tried to arm a second window (R-3.1.1) · log INFO
    case windowAlreadyArmed(spotName: String)

    // MARK: Subscription — ERR-SUB
    /// ERR-SUB-001 · a Pro-gated action was attempted on the free tier · log INFO
    case entitlementRequired(feature: String)
    /// ERR-SUB-002 · StoreKit purchase failed or was unverified · log ERROR
    case purchaseFailed(underlying: String)

    // MARK: Sync — ERR-SYN
    /// ERR-SYN-001 · CloudKit conflict on a Spot or WindowRule · log WARN.
    /// Never resolved by silent last-write-wins — the user picks.
    case syncConflict(entityId: String)

    // MARK: Data integrity — ERR-DAT
    /// ERR-DAT-001 · predictions behind an armed window changed · log WARN
    case dataInvalidated(reason: String)

    // MARK: - User-facing copy (§9.4 "User Message (final)")

    var errorDescription: String? {
        switch self {
        case .networkUnavailable:
            return String(localized: "error.network.unavailable")
        case .requestTimedOut:
            return String(localized: "error.network.timeout")
        case .predictionsUnavailable:
            return String(localized: "error.tide.predictions_unavailable")
        case .predictionGap:
            return String(localized: "error.tide.prediction_gap")
        case .predictionHorizonExceeded:
            return String(localized: "error.tide.horizon_exceeded")
        case .noStationInRange:
            return String(localized: "error.geo.no_station_in_range")
        case .locationPermissionDenied:
            return String(localized: "error.geo.location_denied")
        case .forecastRejected, .forecastUnavailable:
            // Deliberately identical copy for 403 and 429: the user's situation
            // is the same (tide-only scores) and the distinction is ours to act
            // on, not theirs to read.
            return String(localized: "error.forecast.unavailable")
        case .accessPointsUnavailable:
            return String(localized: "error.osm.access_points_unavailable")
        case .validationFailed:
            return String(localized: "error.validation.failed")
        case .liveActivityUnavailable:
            return String(localized: "error.live_activity.unavailable")
        case .windowAlreadyArmed:
            return String(localized: "error.live_activity.already_armed")
        case .entitlementRequired:
            return String(localized: "error.subscription.entitlement_required")
        case .purchaseFailed:
            return String(localized: "error.subscription.purchase_failed")
        case .syncConflict:
            return String(localized: "error.sync.conflict")
        case .dataInvalidated:
            return String(localized: "error.data.invalidated")
        }
    }

    // MARK: - Retry policy

    /// Whether offering a retry is honest.
    ///
    /// `forecastRejected` is deliberately NOT retryable even though it is a
    /// network error: a 403 from MET Norway means our own request was
    /// non-compliant, so re-issuing it unchanged is both futile and, per §20.5,
    /// TOS-relevant behaviour.
    var isRetryable: Bool {
        switch self {
        case .networkUnavailable,
             .requestTimedOut,
             .predictionsUnavailable,
             .predictionGap,
             .forecastUnavailable,
             .accessPointsUnavailable,
             .purchaseFailed,
             .syncConflict:
            return true

        case .forecastRejected,
             .predictionHorizonExceeded,
             .noStationInRange,
             .locationPermissionDenied,
             .validationFailed,
             .liveActivityUnavailable,
             .windowAlreadyArmed,
             .entitlementRequired,
             .dataInvalidated:
            return false
        }
    }

    /// The §9.4 code, for logs and diagnostics. Never shown to the user.
    var code: String {
        switch self {
        case .networkUnavailable:           return "ERR-NET-001"
        case .requestTimedOut:              return "ERR-NET-002"
        case .predictionsUnavailable:       return "ERR-TID-001"
        case .predictionGap:                return "ERR-TID-002"
        case .predictionHorizonExceeded:    return "ERR-TID-003"
        case .noStationInRange:             return "ERR-GEO-001"
        case .locationPermissionDenied:     return "ERR-GEO-002"
        case .forecastRejected:             return "ERR-FCT-001"
        case .forecastUnavailable:          return "ERR-FCT-002"
        case .accessPointsUnavailable:      return "ERR-OSM-001"
        case .validationFailed:             return "ERR-VAL-001"
        case .liveActivityUnavailable:      return "ERR-LIV-001"
        case .windowAlreadyArmed:           return "ERR-LIV-002"
        case .entitlementRequired:          return "ERR-SUB-001"
        case .purchaseFailed:               return "ERR-SUB-002"
        case .syncConflict:                 return "ERR-SYN-001"
        case .dataInvalidated:              return "ERR-DAT-001"
        }
    }
}
