//
//  PlaceSearchService.swift
//  TideWindow
//
//  Domain layer — interface only, Foundation import only.
//
//  §16.3 specifies a search field on Add Spot step 1 alongside the name field.
//  It is not a convenience: with location denied (AC5's own path) the map opens
//  at continental zoom, where one pixel is tens of kilometres and a pin cannot
//  practically be placed inside R-1.1.1's 40 km binding radius by tapping. The
//  two inputs were specified together because the map alone is not usable there.
//

import Foundation

/// One place the user can pick to position the pin.
struct PlaceResult: Identifiable, Equatable, Sendable {
    let id: String
    let name: String
    /// Region, state or locality — enough to tell two same-named places apart,
    /// which matters on a coastline where "Bay View" is not unique.
    let subtitle: String
    let coordinate: Coordinate
}

protocol PlaceSearchService: Sendable {
    /// Natural-language place lookup. Returns [] for a blank query rather than
    /// throwing — an empty search box is not an error state.
    func search(_ query: String) async throws -> [PlaceResult]
}
