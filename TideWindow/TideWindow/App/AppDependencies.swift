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
import WidgetKit

@Observable
@MainActor
final class AppDependencies {
    /// Injected everywhere "now" is needed. See `AppClock` for why this is not
    /// an implementation detail.
    let clock: any AppClock

    let stationIndex: any StationIndex
    let entitlement: any EntitlementService
    let purchases: any PurchaseService
    /// R-3.1.1 / R-4.1.2. Owned here so the arm flow and Settings read one value.
    let settings: UserSettingsStore
    @ObservationIgnored private var reminderUpdate: Task<Void, Never>?

    /// TASK_5.2. One entitlement, one revision ledger — both `@Observable`, both
    /// injected with these dependencies, so no screen keeps a private copy of a
    /// fact another screen can change.
    let entitlements: EntitlementStore
    let data = AppDataStore()

    /// TASK_5.3. Owns the scene-phase decision so it is one rule, not a
    /// condition re-derived by each screen.
    let lifecycle: AppLifecycle
    let placeSearch: any PlaceSearchService

    let spotRepository: any SpotRepository
    let ruleRepository: any RuleRepository
    let tidePredictions: any TidePredictionRepository
    let forecast: any ForecastRepository
    let outcomes: any OutcomeRepository
    let windows: any WindowRepository
    let accessPoints: any AccessPointRepository
    let liveActivities: any LiveActivityCoordinating
    let notifications: any NotificationScheduling
    /// The widget keeps what it last read, for up to a day, until it is told to
    /// read again (§17.7).
    @ObservationIgnored let reloadWidget: () -> Void

    /// No parameter may default to a mock. A forgotten argument then compiles,
    /// and `live()` ships the mock: that is how every user became Pro (G1).
    /// Anything without a real default has to be named at each call site.
    init(
        clock: any AppClock = SystemClock(),
        stationIndex: any StationIndex = BundledStationIndex(),
        spotRepository: any SpotRepository,
        ruleRepository: any RuleRepository,
        tidePredictions: (any TidePredictionRepository)? = nil,
        forecast: any ForecastRepository = FallbackForecastRepository(
            primary: NWSForecastRepository(), fallback: MetNoForecastRepository()
        ),
        outcomes: any OutcomeRepository,
        windows: any WindowRepository,
        accessPoints: any AccessPointRepository = OverpassAccessPointRepository(),
        liveActivities: any LiveActivityCoordinating = LiveActivityCoordinator(),
        notifications: any NotificationScheduling = UserNotificationScheduler(),
        entitlement: any EntitlementService,
        purchases: any PurchaseService,
        placeSearch: any PlaceSearchService = MapKitPlaceSearchService(),
        settings: UserSettingsStore? = nil,
        reloadWidget: @escaping () -> Void = {
            WidgetCenter.shared.reloadTimelines(ofKind: WindowTimeline.kind)
        }
    ) {
        self.settings = settings ?? UserSettingsStore()
        self.clock = clock
        self.stationIndex = stationIndex
        self.spotRepository = spotRepository
        self.ruleRepository = ruleRepository
        // The tide repository needs the station index for R-1.2.2's datum, so it
        // cannot be a plain default argument — the index is a sibling property.
        self.tidePredictions = tidePredictions
            ?? CoOpsTidePredictionRepository(stationIndex: stationIndex)
        self.forecast = forecast
        self.outcomes = outcomes
        self.windows = windows
        self.accessPoints = accessPoints
        self.liveActivities = liveActivities
        self.notifications = notifications
        self.entitlement = entitlement
        self.purchases = purchases
        self.entitlements = EntitlementStore(service: entitlement)
        self.lifecycle = AppLifecycle(clock: clock)
        self.placeSearch = placeSearch
        self.reloadWidget = reloadWidget
        self.data.onChange = reloadWidget
        self.settings.onLeadMinutesChanged = { [weak self] in self?.updateReminder() }
    }

    /// Waits for the stepper to come to rest: holding it down passes through
    /// every value, and only the last one is the user's.
    private func updateReminder() {
        reminderUpdate?.cancel()
        reminderUpdate = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(300))
            guard Task.isCancelled == false else { return }
            await self?.makeArmWindowViewModel().leadTimeChanged()
        }
    }

    func makeSpotDetailViewModel() -> SpotDetailViewModel {
        SpotDetailViewModel(
            spots: spotRepository, windows: windows, rules: ruleRepository,
            stationIndex: stationIndex,
            predictions: tidePredictions, forecast: forecast, clock: clock
        )
    }

    func makeStationPickerViewModel(spotId: UUID) -> StationPickerViewModel {
        let viewModel = StationPickerViewModel(
            spotId: spotId, spots: spotRepository, stationIndex: stationIndex, clock: clock
        )
        viewModel.onSpotsChanged = { [data] in data.spotsDidChange() }
        return viewModel
    }

    func makeSpotsViewModel() -> SpotsViewModel {
        let viewModel = SpotsViewModel(
            spots: spotRepository, windows: windows, entitlements: entitlements, clock: clock
        )
        viewModel.onSpotsChanged = { [data] in data.spotsDidChange() }
        return viewModel
    }

    func makePaywallViewModel(context: PaywallContext) -> PaywallViewModel {
        PaywallViewModel(
            context: context, purchases: purchases, entitlements: entitlements
        )
    }

    func makeRuleEditorViewModel(spotId: UUID) -> RuleEditorViewModel {
        RuleEditorViewModel(
            spotId: spotId, spots: spotRepository, rules: ruleRepository,
            windows: windows, forecast: forecast,
            entitlements: entitlements, clock: clock
        )
    }

    func makeArmWindowViewModel() -> ArmWindowViewModel {
        let viewModel = ArmWindowViewModel(
            windows: windows, spots: spotRepository,
            activities: liveActivities, notifications: notifications,
            entitlement: entitlement, stationIndex: stationIndex,
            predictions: tidePredictions, forecast: forecast, clock: clock,
            armLeadMinutes: { [settings] in settings.armLeadMinutes }
        )
        // TASK_5.2: arming re-ranks the Windows list (R-2.3.1 pins an armed
        // window to position 1). Wired here so every construction site gets it.
        viewModel.onWindowsChanged = { [data] in data.windowsDidChange() }
        return viewModel
    }

    func makeOutcomeViewModel(windowId: UUID) -> OutcomeViewModel {
        OutcomeViewModel(
            windowId: windowId, windows: windows, spots: spotRepository,
            stationIndex: stationIndex, repository: outcomes, clock: clock
        )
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

    func makeWindowsViewModel() -> WindowsViewModel {
        let viewModel = WindowsViewModel(
            spotRepository: spotRepository,
            ruleRepository: ruleRepository,
            windowRepository: windows,
            derivation: WindowDerivationService(predictions: tidePredictions, clock: clock),
            forecast: forecast,
            entitlement: entitlement,
            stationIndex: stationIndex,
            clock: clock
        )
        viewModel.onScoresSaved = { [data] in data.scoresWereSaved() }
        return viewModel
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
            let stationIndex = BundledStationIndex()
            let (tides, accessPoints) = livePublicData(stationIndex: stationIndex)
            let spots = SwiftDataSpotRepository(modelContainer: container)
            let dependencies = AppDependencies(
                stationIndex: stationIndex,
                spotRepository: spots,
                ruleRepository: SwiftDataRuleRepository(modelContainer: container),
                tidePredictions: tides,
                outcomes: SwiftDataOutcomeRepository(modelContainer: container),
                windows: SwiftDataWindowRepository(modelContainer: container),
                accessPoints: accessPoints,
                entitlement: StoreKitEntitlementService(),
                purchases: StoreKitPurchaseService()
            )
            Task {
                if await spots.updateStations(from: stationIndex) { dependencies.reloadWidget() }
            }
            return dependencies
        } catch {
            AppLogger.data.error("Persistent store unavailable; running in memory this session")
            return inMemoryFallback()
        }
    }

    /// NOAA and OpenStreetMap behind what was saved from them. If the cache
    /// cannot be opened the app still works, it just asks them every time.
    private static func livePublicData(
        stationIndex: any StationIndex
    ) -> (any TidePredictionRepository, any AccessPointRepository) {
        let noaa = CoOpsTidePredictionRepository(stationIndex: stationIndex)
        let overpass = OverpassAccessPointRepository()
        do {
            let container = try TidePredictionCache.makeContainer()
            return (
                CachingTidePredictionRepository(
                    upstream: noaa,
                    cache: TidePredictionCache(modelContainer: container), clock: SystemClock()
                ),
                CachingAccessPointRepository(
                    upstream: overpass,
                    cache: AccessPointCache(modelContainer: container), clock: SystemClock()
                )
            )
        } catch {
            AppLogger.data.error("Public data cache unavailable; NOAA and Overpass are asked every time")
            return (noaa, overpass)
        }
    }

    /// Only the STORAGE is in memory. Purchases stay real: a broken database
    /// must neither unlock Pro nor take it away from a subscriber.
    static func inMemoryFallback() -> AppDependencies {
        AppDependencies(
            spotRepository: MockSpotRepository(),
            ruleRepository: MockRuleRepository(),
            outcomes: MockOutcomeRepository(),
            windows: MockWindowRepository(),
            entitlement: StoreKitEntitlementService(),
            purchases: StoreKitPurchaseService()
        )
    }

    #if DEBUG
    /// A populated container for `-screen` launches (FW-16) and previews that
    /// need content rather than an empty state. Deterministic throughout: fixed
    /// clock, canned extremes, canned forecast — so a capture is comparable
    /// against a baseline instead of drifting with the tide and the hour.
    static func fixture(
        at instant: Date = Date(timeIntervalSince1970: 1_786_000_000)
    ) -> AppDependencies {
        let spots = FixtureData.spots(from: instant)
        let rules = FixtureData.rules(for: spots)
        // For the UI test of the question that follows a window.
        let endedWindow = ProcessInfo.processInfo.arguments.contains("-endedWindow")
            ? FixtureData.endedArmedWindow(for: spots, from: instant) : []
        return AppDependencies(
            clock: FixedClock(at: instant),
            stationIndex: MockStationIndex(),
            spotRepository: MockSpotRepository(spots: spots),
            ruleRepository: MockRuleRepository(rules: rules),
            tidePredictions: MockTidePredictionRepository(
                extremes: MockTidePredictionRepository.oneDay(from: instant)
            ),
            forecast: MockForecastRepository(
                samples: MockForecastRepository.calmDay(from: instant, hours: 48)
            ),
            outcomes: MockOutcomeRepository(),
            windows: MockWindowRepository(
                windows: FixtureData.windows(for: spots, from: instant) + endedWindow
            ),
            accessPoints: MockAccessPointRepository(
                points: FixtureData.accessPoints(for: spots, from: instant)
            ),
            liveActivities: MockLiveActivityCoordinator(),
            notifications: MockNotificationScheduler(authorized: true),
            entitlement: MockEntitlementService(entitlement: .pro),
            purchases: MockPurchaseService()
        )
    }
    #endif

    /// Previews and visual-capture runs: deterministic clock so a rendered
    /// screen is identical across runs, which `ui-visual-capture.sh --baseline`
    /// / `--diff` depends on, and an in-memory repository so a capture can never
    /// write to a real store.
    static func preview(
        at instant: Date = Date(timeIntervalSince1970: 1_786_000_000)
    ) -> AppDependencies {
        AppDependencies(
            clock: FixedClock(at: instant),
            stationIndex: MockStationIndex(),
            spotRepository: MockSpotRepository(),
            ruleRepository: MockRuleRepository(),
            tidePredictions: MockTidePredictionRepository(),
            forecast: MockForecastRepository(),
            outcomes: MockOutcomeRepository(),
            windows: MockWindowRepository(),
            accessPoints: MockAccessPointRepository(),
            liveActivities: MockLiveActivityCoordinator(),
            notifications: MockNotificationScheduler(),
            entitlement: MockEntitlementService(entitlement: .pro),
            purchases: MockPurchaseService()
        )
    }
}
