//
//  SharedStateTests.swift
//  TideWindowTests
//
//  TASK_5.2 — shared-state audit.
//
//  Each test here pins a defect that was REAL before this task: a second place
//  holding a fact, disagreeing with the first the moment one of them missed an
//  update. The phase spec names the symptom exactly — "the list didn't refresh
//  after I edited the item".
//

import Foundation
import Testing
@testable import TideWindow

@Suite("Shared state — TASK_5.2", .serialized)
@MainActor
struct SharedStateTests {

    private func store(_ entitlement: Entitlement) -> EntitlementStore {
        EntitlementStore(service: MockEntitlementService(entitlement: entitlement))
    }

    // MARK: - Entitlement

    /// R-4.1.1's floor, before anything has been asked. An optimistic `.pro`
    /// would unlock Pro features for a free user for as long as the first
    /// check takes.
    @Test("Entitlement starts free and unresolved")
    func startsFreeAndUnresolved() {
        let subject = store(.pro)
        #expect(subject.current == .free)
        #expect(subject.hasResolved == false)
        #expect(subject.isPro == false)
    }

    /// "Not asked yet" and "asked, and they are free" are different facts. A
    /// screen that gates on `.free` before the first check flashes a paywall
    /// CTA at a subscriber.
    @Test("Resolution is distinguishable from being free")
    func resolutionIsDistinguishable() async {
        let subject = store(.free)
        await subject.refresh()
        #expect(subject.current == .free)
        #expect(subject.hasResolved, "asked, and they are free — not the same as unasked")
    }

    /// THE defect this store exists for. `RuleEditorViewModel.load()` guards on
    /// `state == .idle`, so an entitlement captured there was never re-read: a
    /// user could buy Pro on the paywall the editor links to, dismiss it, and
    /// find the editor behind still locked with no way out but relaunching.
    @Test("A purchase is visible to every reader immediately")
    func purchaseIsVisibleEverywhere() async {
        let subject = store(.free)
        await subject.refresh()
        #expect(subject.isPro == false)

        // What the paywall does on a successful purchase.
        await subject.apply(.pro)

        // Every screen reads the SAME object, so there is nothing to propagate.
        #expect(subject.isPro)
        #expect(subject.current == .pro)
    }

    /// The rule editor's gate now reads through the store rather than a
    /// snapshot, which is what makes the case above recoverable.
    @Test("The rule editor's editability follows the store, not a snapshot")
    func ruleEditorFollowsTheStore() async {
        let spot = Spot(
            id: UUID(), name: "Bodega Head", latitude: 38.3, longitude: -123.0,
            status: .active, createdAt: .now, updatedAt: .now,
            sortIndex: 0, stationId: "9415625"
        )
        let entitlements = store(.free)
        let viewModel = RuleEditorViewModel(
            spotId: spot.id,
            spots: MockSpotRepository(spots: [spot]),
            rules: MockRuleRepository(rules: [spot.id: RulePresets.lastOfTheEbb()]),
            windows: MockWindowRepository(),
            forecast: MockForecastRepository(),
            entitlements: entitlements,
            clock: FixedClock(at: Date(timeIntervalSince1970: 1_786_000_000))
        )

        await viewModel.load()
        #expect(viewModel.isEditable == false, "AC4: a free user cannot edit")

        // The purchase happens on a DIFFERENT screen, while this one is alive.
        await entitlements.apply(.pro)

        #expect(viewModel.isEditable, "the editor must unlock without reloading")
    }

    // MARK: - Revisions

    /// The ledger holds revisions, never entities. Caching `[Spot]` here would
    /// create exactly the second source of truth this task forbids.
    @Test("Revisions advance on change")
    func revisionsAdvance() {
        let data = AppDataStore()
        let spots = data.spotsRevision
        let windows = data.windowsRevision

        data.spotsDidChange()
        #expect(data.spotsRevision == spots + 1)
    }

    /// R-2.1.1: a spot's station binding determines its windows, so adding or
    /// re-binding a spot invalidates them. Leaving the caller to remember that
    /// is how one caller forgets.
    @Test("A spot change also invalidates windows")
    func spotChangeInvalidatesWindows() {
        let data = AppDataStore()
        let before = data.windowsRevision
        data.spotsDidChange()
        #expect(data.windowsRevision == before + 1)
    }

    /// G19. Through the real factories, because the wiring is what was missing.
    @Test("Archiving a spot tells the other screens")
    func archivingReportsAChange() async throws {
        let deps = AppDependencies.fixture()
        let spots = deps.makeSpotsViewModel()
        await spots.load()
        let target = try #require(spots.state.value?.first)
        let before = (deps.data.spotsRevision, deps.data.windowsRevision)

        await spots.archive(target)

        #expect(deps.data.spotsRevision > before.0)
        #expect(deps.data.windowsRevision > before.1)
    }

    @Test("Changing a spot's station tells the other screens")
    func changingStationReportsAChange() async throws {
        let deps = AppDependencies.fixture()
        let spot = try #require(try await deps.spotRepository.fetchAll().first)
        let picker = deps.makeStationPickerViewModel(spotId: spot.id)
        await picker.load()
        let other = try #require(picker.state.value?.first { $0.station.id != spot.stationId && $0.isWithinBindingRange })
        let before = deps.data.windowsRevision

        await picker.select(other)

        #expect(deps.data.windowsRevision > before)
    }

    /// R-2.2.1: the rule IS the scoring input. A rule saved without
    /// invalidating windows leaves every list showing scores computed against
    /// thresholds the user has since edited — the most confusing possible
    /// state for a product whose whole claim is that the score is explainable.
    @Test("A rule change also invalidates windows")
    func ruleChangeInvalidatesWindows() {
        let data = AppDataStore()
        let before = data.windowsRevision
        data.rulesDidChange()
        #expect(data.rulesRevision == 1)
        #expect(data.windowsRevision == before + 1)
    }

    /// R-2.3.1 pins an armed window to position 1, so arming re-ranks the list.
    /// Before this, nothing told the Windows list: it reloaded only on a manual
    /// pull, so a user could arm on Spot Detail, go back, and see the window
    /// still sitting in score order.
    @Test("Arming reports a window change")
    func armingReportsAChange() async {
        let now = Date(timeIntervalSince1970: 1_786_000_000)
        let spot = Spot(
            id: UUID(), name: "Bodega Head", latitude: 38.3, longitude: -123.0,
            status: .active, createdAt: now, updatedAt: now,
            sortIndex: 0, stationId: "9415625"
        )
        let window = TideWindow(
            id: UUID(), spotId: spot.id,
            startAt: now.addingTimeInterval(3600),
            endAt: now.addingTimeInterval(10_800),
            midHeightMeters: 1.0, score: 82, verdict: .go, confidence: .full,
            status: .scored, tideFactor: 1, windFactor: 0.8, conditionFactor: 1,
            rationale: "Falling tide, gust 9 kt from NW", scoredAt: now
        )

        let data = AppDataStore()
        let viewModel = ArmWindowViewModel(
            windows: MockWindowRepository(windows: [window]),
            spots: MockSpotRepository(spots: [spot]),
            activities: MockLiveActivityCoordinator(),
            notifications: MockNotificationScheduler(authorized: true),
            entitlement: MockEntitlementService(entitlement: .pro),
            stationIndex: MockStationIndex(),
            predictions: MockTidePredictionRepository(), forecast: MockForecastRepository(),
            clock: FixedClock(at: now)
        )
        viewModel.onWindowsChanged = { data.windowsDidChange() }

        let before = data.windowsRevision
        await viewModel.arm(windowId: window.id)

        #expect(
            data.windowsRevision > before,
            "R-2.3.1 pins an armed window to position 1 — the list must re-rank"
        )
    }
}
