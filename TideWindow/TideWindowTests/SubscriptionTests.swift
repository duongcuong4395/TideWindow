//
//  SubscriptionTests.swift
//  TideWindowTests
//
//  E04-F02 AC1 · AC2 · AC3 · AC4 · AC6. R-4.1.1 · R-4.1.3.
//

import Foundation
import Testing
@testable import TideWindow

@Suite("Downgrade — E04-F02 AC4 · R-4.1.3")
struct DowngradeTests {

    private let epoch = Date(timeIntervalSince1970: 1_786_000_000)

    private func spot(_ name: String, daysAgo: Double, status: SpotStatus = .active) -> Spot {
        let created = epoch.addingTimeInterval(-daysAgo * 86_400)
        return Spot(
            id: UUID(), name: name, latitude: 38.3, longitude: -123.0,
            status: status, createdAt: created, updatedAt: created,
            sortIndex: 0, stationId: "9415625"
        )
    }

    /// AC4's own wording: "a unit test asserts row counts before and after are
    /// equal". This is the single most destructive thing the app can do — it
    /// runs unasked, on data the user paid to keep, at the moment they stopped
    /// paying. Archiving is reversible; deleting is not.
    @Test("A downgrade archives, and loses nothing")
    func downgradeLosesNothing() {
        let spots = (1...7).map { spot("Spot \($0)", daysAgo: Double($0)) }
        let plan = DowngradeUseCase.plan(for: spots)

        #expect(plan.total == spots.count, "AC4: row counts before and after must be equal")
        #expect(plan.retained.count == EntitlementLimits.freeSpotCap)
        #expect(plan.archived.count == spots.count - EntitlementLimits.freeSpotCap)
        #expect(Set(plan.retained).isDisjoint(with: Set(plan.archived)))
    }

    /// "The 3 most RECENT". By `createdAt`, not by `sortIndex` — sort order is
    /// a display preference the user can drag around, and which spots survive a
    /// downgrade must not depend on how they last arranged their list.
    @Test("The most recently created spots are the ones retained")
    func retainsMostRecent() {
        let newest = spot("Newest", daysAgo: 1)
        let middle = spot("Middle", daysAgo: 2)
        let third  = spot("Third",  daysAgo: 3)
        let oldest = spot("Oldest", daysAgo: 90)

        let plan = DowngradeUseCase.plan(for: [oldest, newest, third, middle])

        #expect(Set(plan.retained) == Set([newest.id, middle.id, third.id]))
        #expect(plan.archived == [oldest.id])
    }

    /// Two spots created in the same second must not archive a different one on
    /// each run — a non-deterministic downgrade is a user watching a different
    /// spot vanish every time they open the app.
    @Test("A downgrade is deterministic when timestamps tie")
    func downgradeIsDeterministic() {
        let tied = (1...5).map { _ in spot("Tied", daysAgo: 3) }
        let first = DowngradeUseCase.plan(for: tied)
        let second = DowngradeUseCase.plan(for: tied.shuffled())
        #expect(first == second)
    }

    /// A free user at or under the cap loses nothing at all.
    @Test("Three or fewer spots archives nothing")
    func underCapArchivesNothing() {
        let spots = (1...3).map { spot("Spot \($0)", daysAgo: Double($0)) }
        let plan = DowngradeUseCase.plan(for: spots)
        #expect(plan.archived.isEmpty)
        #expect(plan.retained.count == 3)
    }

    /// R-4.1.1 in reverse: resubscribing restores everything, which is only
    /// possible because the downgrade never deleted.
    @Test("Resubscribing restores every archived spot")
    func restoreBringsEverythingBack() {
        let archived = (1...4).map { spot("Old \($0)", daysAgo: Double($0), status: .archived) }
        let active = (1...3).map { spot("New \($0)", daysAgo: Double($0)) }
        #expect(DowngradeUseCase.restorePlan(for: archived + active).count == 4)
    }
}

@Suite("Entitlement cache — E04-F02 AC2")
struct EntitlementCacheTests {

    private let now = Date(timeIntervalSince1970: 1_786_000_000)

    /// AC2's core promise. A Pro user on a plane must stay Pro — and returning
    /// `.free` here would not merely hide features, it would trigger R-4.1.3's
    /// archive because the network was down.
    @Test("StoreKit unreachable honours the last cached entitlement at any age")
    func unreachableHonoursCache() async {
        let stale = now.addingTimeInterval(-30 * 86_400)
        let service = StoreKitEntitlementService(
            store: InMemoryEntitlementCache((.pro, stale)),
            clock: FixedClock(at: now),
            resolve: { nil }          // unreachable
        )
        #expect(await service.current() == .pro)
    }

    /// "If none was ever cached, `.free` is the floor."
    @Test("Unreachable with no cache falls back to free")
    func unreachableWithNoCacheIsFree() async {
        let service = StoreKitEntitlementService(
            store: InMemoryEntitlementCache(),
            clock: FixedClock(at: now),
            resolve: { nil }
        )
        #expect(await service.current() == .free)
    }

    /// "A cached value within 24 h is acceptable" — and must not cost a
    /// round-trip.
    @Test("A fresh cache is used without asking StoreKit")
    func freshCacheSkipsStoreKit() async {
        actor Counter { var count = 0; func bump() { count += 1 } }
        let counter = Counter()

        let service = StoreKitEntitlementService(
            store: InMemoryEntitlementCache((.pro, now.addingTimeInterval(-3600))),
            clock: FixedClock(at: now),
            resolve: { await counter.bump(); return .free }
        )

        #expect(await service.current() == .pro)
        #expect(await counter.count == 0, "a fresh cache must not hit StoreKit")
    }

    /// Past 24 hours the cache is re-verified — otherwise a cancelled
    /// subscription would stay Pro forever.
    @Test("A cache older than 24 hours is re-verified")
    func staleCacheIsReverified() async {
        let service = StoreKitEntitlementService(
            store: InMemoryEntitlementCache((.pro, now.addingTimeInterval(-25 * 3600))),
            clock: FixedClock(at: now),
            resolve: { .free }
        )
        #expect(await service.current() == .free, "the subscription has lapsed")
    }

    /// A clock that moved backwards — time zone change, or the user setting the
    /// date — must not make a cache valid forever.
    @Test("A negative cache age is treated as stale")
    func negativeAgeIsStale() async {
        let service = StoreKitEntitlementService(
            store: InMemoryEntitlementCache((.pro, now.addingTimeInterval(86_400))),
            clock: FixedClock(at: now),
            resolve: { .free }
        )
        #expect(await service.current() == .free)
    }
}

@Suite("Paywall — E04-F02 AC1 · AC2 · AC3 · AC6", .serialized)
@MainActor
struct PaywallViewModelTests {

    private func makeViewModel(
        context: PaywallContext = .customRule,
        purchases: MockPurchaseService = MockPurchaseService()
    ) -> (PaywallViewModel, MockPurchaseService) {
        let viewModel = PaywallViewModel(
            context: context, purchases: purchases,
            entitlements: EntitlementStore(service: MockEntitlementService(entitlement: .free))
        )
        return (viewModel, purchases)
    }

    // MARK: - AC1

    /// "The paywall always names the feature that triggered it at the top."
    @Test("Each context names its own trigger")
    func headlineNamesTheTrigger() {
        let (customRule, _) = makeViewModel(context: .customRule)
        #expect(customRule.headline == "Custom rules are part of TideWindow Pro.")

        // Every context must produce a DISTINCT headline — a shared generic
        // string would satisfy "names the feature" only by accident.
        let headlines = [PaywallContext.spotCap, .customRule, .horizon, .liveActivity]
            .map { makeViewModel(context: $0).0.headline }
        #expect(Set(headlines).count == headlines.count)
    }

    // MARK: - AC6 CONCURRENT

    /// "Double-tapping 'Start free trial' issues exactly one purchase request."
    ///
    /// The two taps are launched while the first purchase is HELD OPEN, which
    /// is the only way to reproduce the real race — without the gate the first
    /// call always completes before the second begins, and the test would pass
    /// against a view model with no guard at all.
    ///
    /// Each step waits for the one before it. A single `Task.yield()` did not:
    /// on a busy machine the second tap came after the first had finished.
    @Test("A double tap issues exactly one purchase", .timeLimit(.minutes(1)))
    func doubleTapPurchasesOnce() async throws {
        let (viewModel, purchases) = makeViewModel()
        await viewModel.load()

        await purchases.hold()
        let first = Task { await viewModel.purchase() }
        await waitForCall(on: purchases)

        var isAnswered = false
        let second = Task {
            await viewModel.purchase()
            isAnswered = true
        }
        // Without the guard the second call is held as well, and never answers.
        while isAnswered == false, await purchases.purchaseCallCount == 1, Task.isCancelled == false {
            await Task.yield()
        }
        try #require(await purchases.purchaseCallCount == 1, "AC6: exactly one request")

        await purchases.release()
        await first.value
        await second.value
        #expect(await purchases.purchaseCallCount == 1, "AC6: exactly one request")
    }

    /// Until the held purchase has reached the store.
    private func waitForCall(on purchases: MockPurchaseService) async {
        while await purchases.purchaseCallCount == 0, Task.isCancelled == false {
            await Task.yield()
        }
    }

    @Test("The CTA is disabled for the duration of a purchase", .timeLimit(.minutes(1)))
    func purchasingDisablesTheCTA() async {
        let (viewModel, purchases) = makeViewModel()
        await viewModel.load()
        #expect(viewModel.isPurchasing == false)

        await purchases.hold()
        let purchase = Task { await viewModel.purchase() }
        await waitForCall(on: purchases)
        #expect(viewModel.isPurchasing, "AC6: disabled from the first tap")
        await purchases.release()
        await purchase.value
        #expect(viewModel.isPurchasing == false)
    }

    // MARK: - AC2 OFFLINE

    /// "the paywall shows 'Can't reach the App Store' with Retry rather than a
    /// blank product list."
    @Test("An unreachable store is an error state, never an empty list")
    func unreachableStoreIsAnError() async {
        let purchases = MockPurchaseService()
        await purchases.setError(.purchaseFailed(underlying: "offline"))
        let (viewModel, _) = makeViewModel(purchases: purchases)

        await viewModel.load()
        #expect(viewModel.state == .error(.purchaseFailed(underlying: "offline")))
    }

    /// An empty catalogue reaches the SAME state. Rendering it as `.loaded([])`
    /// is precisely the blank product list the AC forbids.
    @Test("An empty catalogue is an error state, not a loaded empty one")
    func emptyCatalogueIsAnError() async {
        let purchases = MockPurchaseService()
        await purchases.setPlans([])
        let (viewModel, _) = makeViewModel(purchases: purchases)

        await viewModel.load()
        if case .error = viewModel.state {} else {
            Issue.record("AC2 forbids a blank product list; got \(viewModel.state)")
        }
    }

    // MARK: - AC3 RESTORE

    @Test("Restore reports success when there is a subscription")
    func restoreSucceeds() async {
        let (viewModel, purchases) = makeViewModel()
        await viewModel.load()
        await viewModel.restore()

        #expect(await purchases.restoreCallCount == 1)
        #expect(viewModel.didPurchase)
    }

    /// Restoring with nothing to restore is not an error, but it must SAY so —
    /// a silent no-op leaves the user tapping the button again.
    @Test("Restore with nothing to restore says so")
    func restoreWithNothingSaysSo() async {
        let purchases = MockPurchaseService()
        await purchases.setRestoreResult(.free)
        let (viewModel, _) = makeViewModel(purchases: purchases)
        await viewModel.load()
        await viewModel.restore()

        #expect(viewModel.didPurchase == false)
        #expect(viewModel.purchaseError != nil)
        #expect(viewModel.purchaseMessage == String(localized: "paywall.restore.none"))
    }

    // MARK: - Cancellation

    /// A user who dismisses the sheet did not fail at anything. Showing an
    /// error tells them they did something wrong.
    @Test("Cancelling is not an error")
    func cancellingIsNotAnError() async {
        let purchases = MockPurchaseService()
        await purchases.setOutcome(.cancelled)
        let (viewModel, _) = makeViewModel(purchases: purchases)
        await viewModel.load()
        await viewModel.purchase()

        #expect(viewModel.purchaseError == nil)
        #expect(viewModel.didPurchase == false)
    }

    /// Ask To Buy. Neither a grant nor a failure — claiming either would be a
    /// lie about a decision a parent has not made yet.
    @Test("A pending purchase grants nothing and reports nothing")
    func pendingIsNeither() async {
        let purchases = MockPurchaseService()
        await purchases.setOutcome(.pending)
        let (viewModel, _) = makeViewModel(purchases: purchases)
        await viewModel.load()
        await viewModel.purchase()

        #expect(viewModel.didPurchase == false)
        #expect(viewModel.purchaseError == nil)
    }
}
