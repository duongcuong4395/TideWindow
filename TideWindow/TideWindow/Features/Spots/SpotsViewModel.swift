//
//  SpotsViewModel.swift
//  TideWindow
//
//  E01-F01 AC1 · R-4.1.1 · R-4.1.3. Tab 2 root (§12.2).
//
//  Zero SwiftUI imports.
//

import Foundation
import Observation

@Observable
@MainActor
final class SpotsViewModel {

    private(set) var state: ViewState<[Spot]> = .idle

    /// R-4.1.1: the free tier caps at 3 ACTIVE spots, checked so the "+" can
    /// route to the paywall instead of failing at save time — a user who
    /// completes a three-step flow and is told "no" at the end has been made to
    /// do work for nothing.
    ///
    /// Read from the shared store, not cached here (TASK_5.2).
    private let entitlements: EntitlementStore

    /// R-4.1.3: archived spots are retained, never deleted, and shown in their
    /// own section so a downgraded user can SEE that nothing was lost.
    private(set) var archived: [Spot] = []

    var isAtFreeCap: Bool {
        entitlements.isPro == false && activeCount >= EntitlementLimits.freeSpotCap
    }

    private(set) var activeCount = 0

    /// TASK_5.2. The Windows list scores this spot, and is on another tab.
    var onSpotsChanged: () -> Void = {}

    private let spots: any SpotRepository

    init(spots: any SpotRepository, entitlements: EntitlementStore) {
        self.spots = spots
        self.entitlements = entitlements
    }

    func load(forceRefresh: Bool = false) async {
        guard forceRefresh || state == .idle || state == .empty else { return }
        if forceRefresh == false { state = .loading }

        await entitlements.refresh()

        do {
            let all = try await spots.fetchAll()
            let active = all
                .filter { $0.status == .active }
                .sorted { $0.sortIndex < $1.sortIndex }
            archived = all
                .filter { $0.status == .archived }
                .sorted { $0.updatedAt > $1.updatedAt }
            activeCount = active.count

            // AC1: an empty ACTIVE list is the empty state even when archived
            // spots exist — the user has nothing they can act on today, and
            // that is what the screen is for.
            state = active.isEmpty ? .empty : .loaded(active)
        } catch let error as AppError {
            state = .error(error)
        } catch {
            state = .error(.validationFailed(field: "spots", reason: "\(error)"))
        }
    }

    /// R-4.1.3: archive, never delete. Reversible by design — this is the same
    /// operation a downgrade performs, and it must be as safe when the user
    /// asks for it as when a lapsed subscription triggers it.
    func archive(_ spot: Spot) async {
        do {
            try await spots.archive(id: spot.id)
            onSpotsChanged()
            await load(forceRefresh: true)
        } catch let error as AppError {
            state = .error(error)
        } catch {
            state = .error(.validationFailed(field: "spots", reason: "\(error)"))
        }
    }

    func retry() async {
        state = .idle
        await load()
    }
}
