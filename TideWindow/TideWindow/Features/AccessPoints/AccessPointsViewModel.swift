//
//  AccessPointsViewModel.swift
//  TideWindow
//
//  E01-F02. §15.4 Tier 2 on Spot Detail — revealed on scroll.
//
//  Its OWN view model rather than more state on `SpotDetailViewModel`, because
//  ERR-OSM-001 is explicit: "a failure here degrades ONE SECTION of Spot Detail
//  and nothing else". Folding this into the screen's `ViewState` would put a
//  volunteer-run third-party service on the path of the tide curve, which is
//  the app's signature moment and does not depend on it.
//
//  Zero SwiftUI imports.
//

import Foundation
import Observation

@Observable
@MainActor
final class AccessPointsViewModel {

    private(set) var state: ViewState<[AccessPoint]> = .idle

    /// AC4: "a `.footnote` reads '20 nearest shown'" — only when the cap
    /// actually applied. Shown unconditionally it would imply a limit the user
    /// never hit.
    private(set) var wasCapped = false

    private let repository: any AccessPointRepository
    private let clock: any AppClock

    init(repository: any AccessPointRepository, clock: any AppClock = SystemClock()) {
        self.repository = repository
        self.clock = clock
    }

    func load(for spot: Spot) async {
        guard state == .idle || state.isError else { return }
        state = .loading

        do {
            let points = try await repository.points(
                near: spot, radiusMeters: Double(OverpassRequest.searchRadiusMeters)
            )
            wasCapped = points.count >= OverpassAccessPointRepository.maximumPersisted
            state = points.isEmpty ? .empty : .loaded(points)
        } catch let error as AppError {
            state = .error(error)
        } catch {
            state = .error(.accessPointsUnavailable)
        }
    }

    /// AC3's Retry. Resets to `.idle` so `load` will run again — the repository
    /// owns the 60 s backoff, so an impatient user cannot bypass it from here.
    func retry(for spot: Spot) async {
        state = .idle
        await load(for: spot)
    }
}

private extension ViewState {
    var isError: Bool {
        if case .error = self { return true }
        return false
    }
}
