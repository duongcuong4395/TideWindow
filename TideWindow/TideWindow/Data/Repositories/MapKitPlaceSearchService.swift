//
//  MapKitPlaceSearchService.swift
//  TideWindow
//
//  MKLocalSearch, plus a mock alongside it (Phase 4 Data-layer rule).
//
//  Minimalism ladder rung 4 — this is a native platform feature, so there is no
//  hand-rolled geocoder here and no fourth network dependency. MKLocalSearch is
//  Apple-served: it does NOT count against the three third-party API budgets in
//  §20.5, and it sends no spot coordinate anywhere (§20.2) — only the text the
//  user typed.
//

import Foundation
import MapKit

struct MapKitPlaceSearchService: PlaceSearchService {

    func search(_ query: String) async throws -> [PlaceResult] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else { return [] }

        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = trimmed
        // The app covers the US coast and the Great Lakes (R-1.1.1), so biasing
        // the search there keeps a query like "Bay View" from returning a
        // European result the user then cannot bind.
        request.region = MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 39.5, longitude: -98.35),
            span: MKCoordinateSpan(latitudeDelta: 60, longitudeDelta: 70)
        )

        do {
            let response = try await MKLocalSearch(request: request).start()
            return response.mapItems.compactMap(Self.result(from:))
        } catch {
            // MKLocalSearch reports "no results" as an error. That is a normal
            // outcome for a typo, not a failure worth surfacing as one.
            if (error as NSError).code == MKError.placemarkNotFound.rawValue {
                return []
            }
            throw AppError.requestTimedOut(service: "Place search")
        }
    }

    private static func result(from item: MKMapItem) -> PlaceResult? {
        let placemark = item.placemark
        let coordinate = placemark.coordinate
        guard coordinate.latitude.isNaN == false,
              coordinate.longitude.isNaN == false else { return nil }

        let name = item.name ?? placemark.name ?? ""
        guard name.isEmpty == false else { return nil }

        let subtitle = [placemark.locality, placemark.administrativeArea]
            .compactMap { $0 }
            .joined(separator: ", ")

        return PlaceResult(
            // Coordinate-keyed so two same-named places stay distinct rows.
            id: "\(name)|\(coordinate.latitude),\(coordinate.longitude)",
            name: name,
            subtitle: subtitle,
            coordinate: Coordinate(
                latitude: coordinate.latitude, longitude: coordinate.longitude
            )
        )
    }
}

struct MockPlaceSearchService: PlaceSearchService {
    var results: [PlaceResult] = MockPlaceSearchService.californiaCoast
    var errorToThrow: AppError?

    func search(_ query: String) async throws -> [PlaceResult] {
        if let errorToThrow { throw errorToThrow }
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else { return [] }
        return results.filter { $0.name.localizedCaseInsensitiveContains(trimmed) }
    }

    /// Real coordinates, so a distance assertion built on them agrees with the
    /// world rather than only with itself.
    static let californiaCoast: [PlaceResult] = [
        PlaceResult(id: "sf", name: "San Francisco", subtitle: "CA",
                    coordinate: Coordinate(latitude: 37.7749, longitude: -122.4194)),
        PlaceResult(id: "bodega", name: "Bodega Bay", subtitle: "Sonoma County, CA",
                    coordinate: Coordinate(latitude: 38.3332, longitude: -123.0481)),
        PlaceResult(id: "reyes", name: "Point Reyes Station", subtitle: "Marin County, CA",
                    coordinate: Coordinate(latitude: 38.0699, longitude: -122.8064)),
    ]
}
