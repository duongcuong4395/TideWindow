//
//  AddSpotViewModel.swift
//  TideWindow
//
//  E01-F01 Spot Capture & Station Binding — three steps: place the pin,
//  confirm the station, choose a rule preset.
//
//  Zero SwiftUI imports (Phase 4 STEP 3 gate). Everything here is testable with
//  mocks and an injected clock.
//

import Foundation
import Observation

@Observable
@MainActor
final class AddSpotViewModel {

    // MARK: - Flow

    enum Step: Int, CaseIterable {
        case placeSpot = 1, confirmStation = 2, choosePreset = 3
    }

    private(set) var step: Step = .placeSpot

    // MARK: - Step 1 — the pin

    var name: String = ""
    var coordinate: Coordinate?

    /// AC5: when location permission is denied the "Use my location" button is
    /// HIDDEN entirely rather than shown-and-failing, and the explanation
    /// appears once as an inline footnote — never as an alert.
    var isLocationAuthorised: Bool = false

    // MARK: Place search (§16.3)

    var searchQuery: String = ""
    private(set) var searchResults: [PlaceResult] = []
    private(set) var isSearching = false

    // MARK: - Step 2 — the station

    private(set) var candidates: [StationCandidate] = []
    var selectedStationId: String?

    var selectedCandidate: StationCandidate? {
        candidates.first { $0.station.id == selectedStationId }
    }

    // MARK: - Step 3 — the rule preset

    var selectedPresetKey: String?

    // MARK: - State

    private(set) var state: ViewState<[StationCandidate]> = .idle

    /// AC4 CONCURRENT. Set SYNCHRONOUSLY on the first tap so a second tap 100 ms
    /// later cannot start a second write. The View binds
    /// `.disabled(isSubmitting)` to this.
    private(set) var isSubmitting = false

    private(set) var lastError: AppError?

    /// AC9 UNSAVED_CHANGES: drives `.interactiveDismissDisabled(isDirty)`.
    var isDirty: Bool {
        name.isEmpty == false || coordinate != nil || selectedStationId != nil
    }

    // MARK: - Dependencies

    private let stationIndex: any StationIndex
    private let spotRepository: any SpotRepository
    private let ruleRepository: any RuleRepository
    private let entitlement: any EntitlementService
    private let binding: any StationBindingUseCase
    private let placeSearch: any PlaceSearchService
    private let clock: any AppClock

    init(
        stationIndex: any StationIndex,
        spotRepository: any SpotRepository,
        ruleRepository: any RuleRepository,
        entitlement: any EntitlementService,
        binding: any StationBindingUseCase = StationBindingUseCaseImpl(),
        placeSearch: any PlaceSearchService = MapKitPlaceSearchService(),
        clock: any AppClock = SystemClock()
    ) {
        self.stationIndex = stationIndex
        self.spotRepository = spotRepository
        self.ruleRepository = ruleRepository
        self.entitlement = entitlement
        self.binding = binding
        self.placeSearch = placeSearch
        self.clock = clock
    }

    // MARK: - Place search

    /// §16.3. Searching NEVER blocks the flow: a failure clears the results and
    /// leaves manual pin placement working, because the map is still a valid
    /// input even when the search service is not.
    func search() async {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard query.isEmpty == false else {
            searchResults = []
            return
        }

        isSearching = true
        defer { isSearching = false }

        do {
            searchResults = try await placeSearch.search(query)
        } catch {
            searchResults = []
        }
    }

    /// Picking a result places the pin. It does NOT auto-advance — R-1.1.1 binds
    /// on Next, and a search hit is a starting point the user may still nudge.
    func selectSearchResult(_ result: PlaceResult) {
        coordinate = result.coordinate
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            name = result.name
        }
        searchResults = []
        searchQuery = ""
        lastError = nil
    }

    // MARK: - Step 1 → 2 : bind a station

    /// R-1.1.1. No network call: the index is a bundled snapshot, which is what
    /// makes AC2 (bind while offline) possible.
    func bindStation() async {
        guard let coordinate else {
            lastError = .validationFailed(field: "spot.coordinate", reason: "no pin placed")
            state = .error(.validationFailed(field: "spot.coordinate", reason: "no pin placed"))
            return
        }

        state = .loading
        lastError = nil

        do {
            let stations = try await stationIndex.nearest(
                to: coordinate.latitude, longitude: coordinate.longitude, limit: 5
            )
            let ranked = try binding.candidates(for: coordinate, in: stations, limit: 5)

            candidates = ranked
            // R-1.1.1: "Default selection = nearest."
            selectedStationId = ranked.first?.station.id
            state = .loaded(ranked)
            step = .confirmStation
        } catch let error as AppError {
            // ERR-GEO-001: the spot is NOT discarded. It stays editable and the
            // recovery action is "Move the pin", so the flow stays on step 1.
            lastError = error
            state = .error(error)
        } catch {
            let wrapped = AppError.validationFailed(field: "station", reason: "\(error)")
            lastError = wrapped
            state = .error(wrapped)
        }
    }

    // MARK: - Step 2 → 3

    func advanceToPresets() {
        guard selectedStationId != nil else { return }
        step = .choosePreset
    }

    func back() {
        guard let previous = Step(rawValue: step.rawValue - 1) else { return }
        step = previous
    }

    // MARK: - Save

    enum SaveOutcome: Equatable {
        case saved(Spot)
        /// R-4.1.1 — route to the paywall, naming the reason.
        case blockedByEntitlement(reason: String)
        case failed(AppError)
    }

    /// AC4: double-tapping "Next" within 100 ms writes exactly ONE Spot.
    /// The guard is the first statement and `isSubmitting` is set before any
    /// `await`, so the second call returns before it can suspend.
    func save() async -> SaveOutcome? {
        guard isSubmitting == false else { return nil }
        isSubmitting = true
        defer { isSubmitting = false }

        guard let coordinate, let selectedCandidate else {
            let error = AppError.validationFailed(field: "spot", reason: "incomplete")
            lastError = error
            return .failed(error)
        }

        // R-4.1.1 free-tier cap, checked against non-archived spots only —
        // archived spots are retained on downgrade and must not count.
        if await entitlement.current() == .free {
            do {
                let existing = try await spotRepository.fetchAll()
                let active = existing.filter { $0.status == .unbound || $0.status == .active }
                if active.count >= EntitlementLimits.freeSpotCap {
                    return .blockedByEntitlement(
                        reason: String(localized: "error.subscription.entitlement_required")
                    )
                }
            } catch let error as AppError {
                lastError = error
                return .failed(error)
            } catch {
                let wrapped = AppError.validationFailed(field: "spots", reason: "\(error)")
                lastError = wrapped
                return .failed(wrapped)
            }
        }

        let now = clock.now
        let spot = Spot(
            id: UUID(),
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            latitude: coordinate.latitude,
            longitude: coordinate.longitude,
            // R-1.1.1 post-condition: a bound spot is `active`.
            status: .active,
            createdAt: now,
            updatedAt: now,
            sortIndex: 0,
            stationId: selectedCandidate.station.id
        )

        // Step 3's whole purpose. Until F-003 this key was captured, validated
        // for step advancement, and then dropped: the user chose a rule in the
        // last step of onboarding and nothing stored it, so every spot arrived
        // in the ranked list with no rule to be scored against.
        let rule = selectedPresetKey.flatMap { RulePresets.rule(for: $0) }

        do {
            try await spotRepository.save(spot, station: selectedCandidate.station)
            if let rule {
                try await ruleRepository.save(rule, forSpot: spot.id)
            }
            // NEVER LOG the coordinate pair (§20.2). The name alone is
            // PII-adjacent, so even this stays `.private`.
            AppLogger.data.info("Spot saved, bound to station \(spot.stationId ?? "-", privacy: .public)")
            return .saved(spot)
        } catch let error as AppError {
            lastError = error
            return .failed(error)
        } catch {
            let wrapped = AppError.validationFailed(field: "spot", reason: "\(error)")
            lastError = wrapped
            return .failed(wrapped)
        }
    }
}
