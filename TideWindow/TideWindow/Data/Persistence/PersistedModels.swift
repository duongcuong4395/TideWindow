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
//  SCOPE: only the models F-001 needs. PersistedTideWindow, PersistedForecastSample,
//  PersistedAccessPoint and PersistedWindowOutcome arrive with F-002/F-003/F-005,
//  alongside the repositories that use them — writing them now would be
//  speculative schema, and a SwiftData migration is a worse thing to guess at
//  than a Swift type.
//

import Foundation
import SwiftData

@Model
final class PersistedSpot {
    @Attribute(.unique) var id: UUID
    var name: String

    // §20.2: precise location is Sensitive. Encrypted at rest and synced only
    // to the user's OWN private CloudKit database.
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
}
