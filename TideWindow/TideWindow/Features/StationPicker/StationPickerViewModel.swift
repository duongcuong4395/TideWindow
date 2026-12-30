//
//  StationPickerViewModel.swift
//  TideWindow
//
//  E01-F01 AC3 · AC6 · R-1.1.1 · R-1.2.2. §12.2 "Station Picker".
//
//  Entry points: Add Spot step 2, and "Change station" on Spot Detail.
//

import Foundation
import Observation

@Observable
@MainActor
final class StationPickerViewModel {

    private(set) var state: ViewState<[StationCandidate]> = .idle
    private(set) var selectedId: String?

    /// AC6: the bundled index can be stale. That does not block binding — it
    /// annotates it — so the screen shows WHEN the list was last checked
    /// rather than pretending it is current.
    private(set) var indexLastChecked: Date?

    /// TASK_5.2. The Windows list scores this spot, and is on another tab.
    var onSpotsChanged: () -> Void = {}

    private let spotId: UUID
    private let spots: any SpotRepository
    private let stationIndex: any StationIndex
    private let clock: any AppClock

    init(
        spotId: UUID, spots: any SpotRepository, stationIndex: any StationIndex,
        clock: any AppClock = SystemClock()
    ) {
        self.spotId = spotId
        self.spots = spots
        self.stationIndex = stationIndex
        self.clock = clock
    }

    func load() async {
        guard state == .idle else { return }
        state = .loading
        do {
            let spot = try await spots.fetch(id: spotId)
            selectedId = spot.stationId

            let stations = try await stationIndex.nearest(
                to: spot.latitude, longitude: spot.longitude, limit: 10
            )
            let origin = Coordinate(latitude: spot.latitude, longitude: spot.longitude)
            let candidates = stations
                .map { station in
                    StationCandidate(
                        station: station,
                        distanceMeters: GreatCircle.distanceMeters(
                            from: origin,
                            to: Coordinate(
                                latitude: station.latitude, longitude: station.longitude
                            )
                        )
                    )
                }
                // Sorted BEFORE anything is dropped. The same ordering defect
                // the Overpass repository had: capping an unsorted list keeps
                // whichever the source happened to emit first.
                .sorted { $0.distanceMeters < $1.distanceMeters }

            // Only a REAL refresh date. `.distantPast` means the record came
            // from the bundled snapshot and was never fetched; formatting it
            // renders "1 Jan 1", which is how this was caught on Provenance.
            indexLastChecked = stations
                .filter { $0.isFromBundledSnapshot == false }
                .map(\.lastMetadataFetch)
                .max()

            // AC3: a spot with NOTHING inside 40 km is the error state, not an
            // empty list — the user needs to move the pin, and saying "no
            // results" would not tell them that.
            guard candidates.contains(where: \.isWithinBindingRange) else {
                state = .error(
                    .noStationInRange(
                        kilometers: Int(
                            StationBindingUseCaseImpl.maximumBindingDistanceMeters / 1000
                        )
                    )
                )
                return
            }
            state = .loaded(candidates)
        } catch let error as AppError {
            state = .error(error)
        } catch {
            state = .error(.validationFailed(field: "stationPicker", reason: "\(error)"))
        }
    }

    /// R-1.2.2: the station carries the datum, so rebinding REPLACES both
    /// together. Writing the id without the station is the defect
    /// `SpotRepository.save(_:station:)` exists to prevent — a spot persisted
    /// bound and read back unbound silently destroys every prediction after it.
    func select(_ candidate: StationCandidate) async {
        // The one already chosen: nothing changes, and nothing is rescored.
        guard candidate.isWithinBindingRange, candidate.station.id != selectedId else { return }
        do {
            var spot = try await spots.fetch(id: spotId)
            spot.stationId = candidate.station.id
            spot.updatedAt = clock.now
            try await spots.save(spot, station: candidate.station)
            selectedId = candidate.station.id
            onSpotsChanged()
        } catch let error as AppError {
            state = .error(error)
        } catch {
            state = .error(.validationFailed(field: "stationPicker", reason: "\(error)"))
        }
    }

    func retry() async {
        state = .idle
        await load()
    }
}
