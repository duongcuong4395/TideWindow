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

    /// The spot just archived, while it can still be taken back (PRD 16.2).
    struct Archived: Equatable {
        let id: UUID
        let name: String
        /// Archiving disarms, and Undo does not arm again. Someone counting on
        /// that reminder has to hear it now.
        let wasArmed: Bool
    }

    private(set) var undoable: Archived?

    private let spots: any SpotRepository
    private let windows: any WindowRepository
    private let clock: any AppClock

    init(
        spots: any SpotRepository, windows: any WindowRepository,
        entitlements: EntitlementStore, clock: any AppClock = SystemClock()
    ) {
        self.spots = spots
        self.windows = windows
        self.entitlements = entitlements
        self.clock = clock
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
            // Another spot has taken the place since: nothing left to offer.
            if isAtFreeCap { undoable = nil }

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
        let armed = try? await windows.armedWindow()
        do {
            try await spots.archive(id: spot.id)
            undoable = Archived(
                id: spot.id, name: spot.name,
                wasArmed: armed?.spotId == spot.id && (armed?.endAt ?? .distantPast) > clock.now
            )
            onSpotsChanged()
            await load(forceRefresh: true)
        } catch let error as AppError {
            state = .error(error)
        } catch {
            state = .error(.validationFailed(field: "spots", reason: "\(error)"))
        }
    }

    /// PRD 9: (archived) × [restore] → active, if the spot cap allows. It did a
    /// moment ago, but another spot may have been added since.
    func undoArchive() async {
        guard let archived = undoable else { return }
        undoable = nil
        await load(forceRefresh: true)
        guard isAtFreeCap == false else { return }
        do {
            try await spots.restore(id: archived.id)
            onSpotsChanged()
            await load(forceRefresh: true)
        } catch let error as AppError {
            state = .error(error)
        } catch {
            state = .error(.validationFailed(field: "spots", reason: "\(error)"))
        }
    }

    /// - Parameter id: the one whose time is up. A later one has its own.
    func expireUndo(_ id: UUID) {
        if undoable?.id == id { undoable = nil }
    }

    func retry() async {
        state = .idle
        await load()
    }
}
