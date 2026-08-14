//
//  StationBinding.swift
//  TideWindow
//
//  Domain layer — Foundation only. R-1.1.1 Station Binding by Proximity.
//
//  Pure and synchronous on purpose: binding must work with NO network (E01-F01
//  AC2) because the station index is a bundled snapshot, and it must be testable
//  without a container.
//

import Foundation

/// A plain geographic coordinate. Distinct from `PrivateCoordinate`, which is a
/// logging wrapper that deliberately cannot be interpolated into a message.
struct Coordinate: Equatable, Sendable {
    let latitude: Double
    let longitude: Double

    /// R-1.1.1 pre-condition. Violated → `AppError.validationFailed`.
    var isValid: Bool {
        (-90...90).contains(latitude) && (-180...180).contains(longitude)
    }
}

enum GreatCircle {
    /// R-1.1.1 names the formula and the constant: haversine, Earth radius
    /// 6,371,008.8 m. Both are fixed here rather than left to a call site,
    /// because a different radius silently moves the 40 km boundary that
    /// AC3 tests to the metre.
    static let earthRadiusMeters = 6_371_008.8

    static func distanceMeters(from a: Coordinate, to b: Coordinate) -> Double {
        let phi1 = a.latitude * .pi / 180
        let phi2 = b.latitude * .pi / 180
        let deltaPhi = (b.latitude - a.latitude) * .pi / 180
        let deltaLambda = (b.longitude - a.longitude) * .pi / 180

        let h = pow(sin(deltaPhi / 2), 2)
            + cos(phi1) * cos(phi2) * pow(sin(deltaLambda / 2), 2)

        return 2 * earthRadiusMeters * asin(min(1, sqrt(h)))
    }
}

/// A station paired with its distance from the spot being bound.
struct StationCandidate: Equatable, Sendable, Identifiable {
    let station: Station
    let distanceMeters: Double

    var id: String { station.id }

    /// R-1.1.1's bound, asked of a candidate rather than recomputed by every
    /// caller. `<=` is deliberate and AC3 makes it a boundary case: exactly
    /// 40,000 m BINDS, 40,001 m does not.
    var isWithinBindingRange: Bool {
        distanceMeters <= StationBindingUseCaseImpl.maximumBindingDistanceMeters
    }
}

// MARK: - Use case

protocol StationBindingUseCase: Sendable {
    /// Nearest candidates, ascending. Throws when none is within range.
    func candidates(for coordinate: Coordinate, in stations: [Station], limit: Int) throws -> [StationCandidate]
}

struct StationBindingUseCaseImpl: StationBindingUseCase {
    /// R-1.1.1: "If the nearest station is > 40,000 m away, present none and
    /// fail." The comparison is `<=`, so exactly 40,000 m BINDS — AC3 asserts
    /// both sides of that boundary, and an accidental `<` would fail a spot the
    /// PRD says must succeed.
    static let maximumBindingDistanceMeters: Double = 40_000

    func candidates(
        for coordinate: Coordinate,
        in stations: [Station],
        limit: Int = 5
    ) throws -> [StationCandidate] {
        guard coordinate.isValid else {
            throw AppError.validationFailed(
                field: "spot.coordinate",
                reason: "latitude must be within -90...90 and longitude within -180...180"
            )
        }

        // Split into named steps rather than one chained expression: the
        // combined map+sort exceeded the type checker's budget outright
        // ("unable to type-check this expression in reasonable time").
        let measured: [StationCandidate] = stations.map { station in
            let target = Coordinate(latitude: station.latitude, longitude: station.longitude)
            let metres = GreatCircle.distanceMeters(from: coordinate, to: target)
            return StationCandidate(station: station, distanceMeters: metres)
        }

        // Total order: distance, then id. Two stations at an identical distance
        // must not reorder between runs, or "the default is the nearest"
        // becomes non-deterministic.
        let ranked = measured.sorted { lhs, rhs in
            if lhs.distanceMeters != rhs.distanceMeters {
                return lhs.distanceMeters < rhs.distanceMeters
            }
            return lhs.station.id < rhs.station.id
        }

        guard let nearest = ranked.first,
              nearest.distanceMeters <= Self.maximumBindingDistanceMeters else {
            // The spot is NOT discarded — it stays `unbound` and editable, and
            // the recovery action is "Move the pin" (ERR-GEO-001).
            throw AppError.noStationInRange(kilometers: 40)
        }

        return Array(ranked.prefix(limit))
    }
}
