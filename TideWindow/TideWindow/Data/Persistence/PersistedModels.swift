//
//  PersistedModels.swift
//  TideWindow
//
//  SwiftData persistence types. PRD §10.1.
//
//  NAMING DEVIATION, deliberate: the PRD names these `@Model` classes `Spot`,
//  `Station` and so on — the same names as the Domain structs. Two types cannot
//  share a name in one module, and merging them would put SwiftData inside the
//  Domain layer, which is exactly what PRD §8 forbids and what lets
//  ScoringUseCase be a pure function. So persistence types carry a `Persisted`
//  prefix and map to and from their Domain counterparts. Field names, types and
//  delete rules are unchanged from §10.1.
//
//  SCOPE: the models F-001 and F-003 need. PersistedTideWindow,
//  PersistedForecastSample, PersistedAccessPoint and PersistedWindowOutcome
//  arrive with the features that use them — writing them now would be
//  speculative schema, and a SwiftData migration is a worse thing to guess at
//  than a Swift type.
//
//  F-003 adds PersistedRule. It is not speculative: without it the preset the
//  user chooses in the last step of Add Spot is dropped, and F-003 has nothing
//  to score against.
//

import Foundation
import SwiftData

@Model
final class PersistedSpot {
    @Attribute(.unique) var id: UUID
    var name: String

    // §20.2: precise location is Sensitive. Encrypted at rest. If sync is ever
    // turned on, only to the user's OWN private CloudKit database.
    @Attribute(.allowsCloudEncryption) var latitude: Double
    @Attribute(.allowsCloudEncryption) var longitude: Double

    var statusRaw: String
    var createdAt: Date
    var updatedAt: Date
    var sortIndex: Int

    /// Nullify, not cascade: re-binding or losing a station must never delete
    /// the user's spot (§9.2 — `archived` is reversible, nothing is destroyed).
    @Relationship(deleteRule: .nullify) var station: PersistedStation?

    init(
        id: UUID, name: String, latitude: Double, longitude: Double,
        statusRaw: String, createdAt: Date, updatedAt: Date, sortIndex: Int,
        station: PersistedStation? = nil
    ) {
        self.id = id
        self.name = name
        self.latitude = latitude
        self.longitude = longitude
        self.statusRaw = statusRaw
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.sortIndex = sortIndex
        self.station = station
    }

    // NEVER LOG: latitude + longitude together · name + coordinates together ·
    // any request URL built from them (§9.1).
}

@Model
final class PersistedStation {
    /// CO-OPS 7-character station id. Public data.
    @Attribute(.unique) var id: String
    var name: String
    var latitude: Double
    var longitude: Double
    var stationTypeRaw: String
    /// "MLLW", or "LWD" for Great Lakes. Never hardcoded at a display site —
    /// the shown datum follows this value (R-1.2.2).
    var datum: String
    var timeZoneIdentifier: String
    var lastMetadataFetch: Date

    init(
        id: String, name: String, latitude: Double, longitude: Double,
        stationTypeRaw: String, datum: String, timeZoneIdentifier: String,
        lastMetadataFetch: Date
    ) {
        self.id = id
        self.name = name
        self.latitude = latitude
        self.longitude = longitude
        self.stationTypeRaw = stationTypeRaw
        self.datum = datum
        self.timeZoneIdentifier = timeZoneIdentifier
        self.lastMetadataFetch = lastMetadataFetch
    }
}

// MARK: - Mapping

extension PersistedSpot {
    var domain: Spot {
        Spot(
            id: id,
            name: name,
            latitude: latitude,
            longitude: longitude,
            status: SpotStatus(rawValue: statusRaw) ?? .draft,
            createdAt: createdAt,
            updatedAt: updatedAt,
            sortIndex: sortIndex,
            stationId: station?.id
        )
    }

    func apply(_ spot: Spot) {
        name = spot.name
        latitude = spot.latitude
        longitude = spot.longitude
        statusRaw = spot.status.rawValue
        updatedAt = spot.updatedAt
        sortIndex = spot.sortIndex
    }

    convenience init(domain spot: Spot, station: PersistedStation?) {
        self.init(
            id: spot.id, name: spot.name,
            latitude: spot.latitude, longitude: spot.longitude,
            statusRaw: spot.status.rawValue,
            createdAt: spot.createdAt, updatedAt: spot.updatedAt,
            sortIndex: spot.sortIndex, station: station
        )
    }
}

extension PersistedStation {
    var domain: Station {
        Station(
            id: id, name: name, latitude: latitude, longitude: longitude,
            stationType: StationType(rawValue: stationTypeRaw) ?? .subordinate,
            datum: datum, timeZoneIdentifier: timeZoneIdentifier,
            lastMetadataFetch: lastMetadataFetch
        )
    }

    convenience init(domain station: Station) {
        self.init(
            id: station.id, name: station.name,
            latitude: station.latitude, longitude: station.longitude,
            stationTypeRaw: station.stationType.rawValue,
            datum: station.datum,
            timeZoneIdentifier: station.timeZoneIdentifier,
            lastMetadataFetch: station.lastMetadataFetch
        )
    }

    func apply(_ station: Station) {
        name = station.name
        latitude = station.latitude
        longitude = station.longitude
        stationTypeRaw = station.stationType.rawValue
        datum = station.datum
        timeZoneIdentifier = station.timeZoneIdentifier
        lastMetadataFetch = station.lastMetadataFetch
    }
}

// MARK: - Rule

/// The user's encoded local knowledge. §10.1 gives this a 1:1 cascade
/// relationship to its spot — cascade here and NOT on the spot's station,
/// because a rule has no meaning without the spot it was written for, whereas
/// a station is shared reference data.
@Model
final class PersistedRule {
    @Attribute(.unique) var id: UUID
    var name: String
    /// nil for a user-authored rule; a `RulePresets` key otherwise.
    var presetKey: String?
    var stagePhaseRaw: String
    var stageFractionMin: Double
    var stageFractionMax: Double
    var heightMinMeters: Double?
    var heightMaxMeters: Double?
    var gustComfortKnots: Double
    var gustCutoffKnots: Double
    var preferredBearingDegrees: Double?
    var bearingArcDegrees: Double
    var cloudMaxPercent: Double
    var lightPreferenceRaw: String
    var isCustom: Bool

    /// The owning spot's id rather than a `@Relationship`: the inverse would
    /// have to be added to PersistedSpot, and a spot may outlive a rule swap.
    var spotId: UUID

    init(
        id: UUID, name: String, presetKey: String?,
        stagePhaseRaw: String, stageFractionMin: Double, stageFractionMax: Double,
        heightMinMeters: Double?, heightMaxMeters: Double?,
        gustComfortKnots: Double, gustCutoffKnots: Double,
        preferredBearingDegrees: Double?, bearingArcDegrees: Double,
        cloudMaxPercent: Double, lightPreferenceRaw: String,
        isCustom: Bool, spotId: UUID
    ) {
        self.id = id
        self.name = name
        self.presetKey = presetKey
        self.stagePhaseRaw = stagePhaseRaw
        self.stageFractionMin = stageFractionMin
        self.stageFractionMax = stageFractionMax
        self.heightMinMeters = heightMinMeters
        self.heightMaxMeters = heightMaxMeters
        self.gustComfortKnots = gustComfortKnots
        self.gustCutoffKnots = gustCutoffKnots
        self.preferredBearingDegrees = preferredBearingDegrees
        self.bearingArcDegrees = bearingArcDegrees
        self.cloudMaxPercent = cloudMaxPercent
        self.lightPreferenceRaw = lightPreferenceRaw
        self.isCustom = isCustom
        self.spotId = spotId
    }
}

extension PersistedRule {
    /// An unreadable enum raw value degrades to the preset default rather than
    /// to a wrong rule: `.falling` scored against a `.rising` spot would produce
    /// confident, wrong verdicts with nothing to signal it.
    var domain: WindowRule {
        WindowRule(
            id: id, name: name, presetKey: presetKey,
            stagePhase: StagePhase(rawValue: stagePhaseRaw) ?? .falling,
            stageFractionMin: stageFractionMin, stageFractionMax: stageFractionMax,
            heightMinMeters: heightMinMeters, heightMaxMeters: heightMaxMeters,
            gustComfortKnots: gustComfortKnots, gustCutoffKnots: gustCutoffKnots,
            preferredBearingDegrees: preferredBearingDegrees,
            bearingArcDegrees: bearingArcDegrees,
            cloudMaxPercent: cloudMaxPercent,
            lightPreference: LightPreference(rawValue: lightPreferenceRaw) ?? .any,
            isCustom: isCustom
        )
    }

    convenience init(domain rule: WindowRule, spotId: UUID) {
        self.init(
            id: rule.id, name: rule.name, presetKey: rule.presetKey,
            stagePhaseRaw: rule.stagePhase.rawValue,
            stageFractionMin: rule.stageFractionMin,
            stageFractionMax: rule.stageFractionMax,
            heightMinMeters: rule.heightMinMeters,
            heightMaxMeters: rule.heightMaxMeters,
            gustComfortKnots: rule.gustComfortKnots,
            gustCutoffKnots: rule.gustCutoffKnots,
            preferredBearingDegrees: rule.preferredBearingDegrees,
            bearingArcDegrees: rule.bearingArcDegrees,
            cloudMaxPercent: rule.cloudMaxPercent,
            lightPreferenceRaw: rule.lightPreference.rawValue,
            isCustom: rule.isCustom, spotId: spotId
        )
    }
}

// MARK: - Outcome

/// §10.1. Retained indefinitely (R-4.2.2) — this is the calibration set behind
/// RK-14's plan to regress the scoring weights against real results, so purging
/// it would destroy the only evidence the formula is right.
@Model
final class PersistedWindowOutcome {
    @Attribute(.unique) var id: UUID
    var windowId: UUID
    var respondedAt: Date
    var attended: Bool
    var assessmentRaw: String?
    var scoreAtArm: Int

    /// AC9: true when the prompt was shown and dismissed without an answer.
    /// Distinct from a row that carries an assessment — "asked and declined" and
    /// "asked and answered" are different facts, and only the second one belongs
    /// in the calibration set.
    var wasDismissed: Bool

    init(
        id: UUID, windowId: UUID, respondedAt: Date, attended: Bool,
        assessmentRaw: String?, scoreAtArm: Int, wasDismissed: Bool
    ) {
        self.id = id
        self.windowId = windowId
        self.respondedAt = respondedAt
        self.attended = attended
        self.assessmentRaw = assessmentRaw
        self.scoreAtArm = scoreAtArm
        self.wasDismissed = wasDismissed
    }
}

extension PersistedWindowOutcome {
    var domain: WindowOutcome {
        WindowOutcome(
            id: id, windowId: windowId, respondedAt: respondedAt,
            attended: attended,
            assessment: assessmentRaw.flatMap(Assessment.init(rawValue:)),
            scoreAtArm: scoreAtArm
        )
    }

    convenience init(domain outcome: WindowOutcome) {
        self.init(
            id: outcome.id, windowId: outcome.windowId,
            respondedAt: outcome.respondedAt, attended: outcome.attended,
            assessmentRaw: outcome.assessment?.rawValue,
            scoreAtArm: outcome.scoreAtArm, wasDismissed: false
        )
    }
}

// MARK: - Window

/// §10.1. Windows are derived from tide extremes on every refresh, so this is
/// not a cache — it is the identity that has to OUTLIVE a refresh:
///
///   · a deep link names a window by UUID and the app has to find its spot
///   · an ARMED window must still be armed after a background refresh, or the
///     Live Activity is running against a window the app has forgotten
///   · a `WindowOutcome` references a window that ended hours ago
///
/// Without it, `.armed` is a value on a struct that is discarded and rebuilt
/// every time the user pulls to refresh.
///
/// `spotId` as a plain value rather than a `@Relationship`: the derivation
/// pipeline is pure and produces value types, and giving it a persistence-object
/// graph to populate would push SwiftData into the Domain layer that PRD §8
/// keeps it out of.
@Model
final class PersistedTideWindow {
    @Attribute(.unique) var id: UUID
    var spotId: UUID
    var startAt: Date
    var endAt: Date
    var midHeightMeters: Double
    var score: Int
    var verdictRaw: String
    var confidenceRaw: String
    var statusRaw: String
    var tideFactor: Double
    var windFactor: Double
    var conditionFactor: Double
    var rationale: String
    var scoredAt: Date
    /// Optional, so a store written before it existed still opens.
    var scoreAtArm: Int?

    init(
        id: UUID, spotId: UUID, startAt: Date, endAt: Date,
        midHeightMeters: Double, score: Int, verdictRaw: String,
        confidenceRaw: String, statusRaw: String,
        tideFactor: Double, windFactor: Double, conditionFactor: Double,
        rationale: String, scoredAt: Date, scoreAtArm: Int? = nil
    ) {
        self.id = id
        self.spotId = spotId
        self.startAt = startAt
        self.endAt = endAt
        self.midHeightMeters = midHeightMeters
        self.score = score
        self.verdictRaw = verdictRaw
        self.confidenceRaw = confidenceRaw
        self.statusRaw = statusRaw
        self.tideFactor = tideFactor
        self.windFactor = windFactor
        self.conditionFactor = conditionFactor
        self.rationale = rationale
        self.scoredAt = scoredAt
        self.scoreAtArm = scoreAtArm
    }
}

extension PersistedTideWindow {
    var domain: TideWindow {
        TideWindow(
            id: id, spotId: spotId, startAt: startAt, endAt: endAt,
            midHeightMeters: midHeightMeters, score: score,
            verdict: Verdict(rawValue: verdictRaw) ?? .skip,
            confidence: WindowConfidence(rawValue: confidenceRaw) ?? .tideOnly,
            status: WindowStatus(rawValue: statusRaw) ?? .derived,
            tideFactor: tideFactor, windFactor: windFactor,
            conditionFactor: conditionFactor,
            rationale: rationale, scoredAt: scoredAt, scoreAtArm: scoreAtArm
        )
    }

    convenience init(domain window: TideWindow) {
        self.init(
            id: window.id, spotId: window.spotId,
            startAt: window.startAt, endAt: window.endAt,
            midHeightMeters: window.midHeightMeters, score: window.score,
            verdictRaw: window.verdict.rawValue,
            confidenceRaw: window.confidence.rawValue,
            statusRaw: window.status.rawValue,
            tideFactor: window.tideFactor, windFactor: window.windFactor,
            conditionFactor: window.conditionFactor,
            rationale: window.rationale, scoredAt: window.scoredAt,
            scoreAtArm: window.scoreAtArm
        )
    }

    /// Everything a new derivation works out. `scoreAtArm` is not among it.
    func apply(_ window: TideWindow) {
        spotId = window.spotId
        startAt = window.startAt
        endAt = window.endAt
        midHeightMeters = window.midHeightMeters
        score = window.score
        verdictRaw = window.verdict.rawValue
        confidenceRaw = window.confidence.rawValue
        statusRaw = window.status.rawValue
        tideFactor = window.tideFactor
        windFactor = window.windFactor
        conditionFactor = window.conditionFactor
        rationale = window.rationale
        scoredAt = window.scoredAt
    }
}
