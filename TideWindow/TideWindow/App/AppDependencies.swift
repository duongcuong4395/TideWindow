//
//  AppDependencies.swift
//  TideWindow
//
//  The DI container. Injected with `@Environment(AppDependencies.self)`.
//
//  Deliberately NOT a singleton (PRD §8): the scoring tests inject a fixed clock
//  and canned station/forecast responses, and a singleton would make that
//  impossible. Every dependency added here must be resolvable to a mock.
//
//  Phase 3 scope: this holds only what exists so far. TASK_3.5 adds the
//  repository and use-case protocols; TASK_3.6 adds KeychainManager, AppLogger
//  and NetworkMonitor. Each arrives as a stored property with a `preview`
//  counterpart below.
//

import Foundation
import Observation

@Observable
@MainActor
final class AppDependencies {
    /// Injected everywhere "now" is needed. See `AppClock` for why this is not
    /// an implementation detail.
    let clock: any AppClock

    let stationIndex: any StationIndex
    let entitlement: any EntitlementService
    let placeSearch: any PlaceSearchService

    let spotRepository: any SpotRepository
    let ruleRepository: any RuleRepository

    init(
        clock: any AppClock = SystemClock(),
        stationIndex: any StationIndex = BundledStationIndex(),
        spotRepository: any SpotRepository,
        ruleRepository: any RuleRepository,
        entitlement: any EntitlementService = MockEntitlementService(entitlement: .pro),
        placeSearch: any PlaceSearchService = MapKitPlaceSearchService()
    ) {
        self.clock = clock
        self.stationIndex = stationIndex
        self.spotRepository = spotRepository
        self.ruleRepository = ruleRepository
        self.entitlement = entitlement
        self.placeSearch = placeSearch
    }

    /// A ViewModel wired to this container's dependencies.
    func makeAddSpotViewModel() -> AddSpotViewModel {
        AddSpotViewModel(
            stationIndex: stationIndex,
            spotRepository: spotRepository,
            ruleRepository: ruleRepository,
            entitlement: entitlement,
            placeSearch: placeSearch,
            clock: clock
        )
    }

    /// The app's real container, backed by the on-disk SwiftData store.
    ///
    /// If the store cannot be opened the app falls back to an in-memory one
    /// rather than crashing on launch: a user with a corrupt store can still
    /// add spots this session, and the failure is logged instead of being a
    /// launch loop. Persistence failure is not worth a dead app.
    static func live() -> AppDependencies {
        do {
            let container = try AppDatabase.makeContainer()
            return AppDependencies(
                spotRepository: SwiftDataSpotRepository(modelContainer: container),
                ruleRepository: SwiftDataRuleRepository(modelContainer: container)
            )
        } catch {
            AppLogger.data.error("Persistent store unavailable; running in memory this session")
            return AppDependencies(
                spotRepository: MockSpotRepository(), ruleRepository: MockRuleRepository()
            )
        }
    }

    /// Previews and visual-capture runs: deterministic clock so a rendered
    /// screen is identical across runs, which `ui-visual-capture.sh --baseline`
    /// / `--diff` depends on, and an in-memory repository so a capture can never
    /// write to a real store.
    static func preview(
        at instant: Date = Date(timeIntervalSince1970: 1_786_000_000)
    ) -> AppDependencies {
        AppDependencies(
            clock: FixedClock(at: instant),
            spotRepository: MockSpotRepository(),
            ruleRepository: MockRuleRepository()
        )
    }
}
