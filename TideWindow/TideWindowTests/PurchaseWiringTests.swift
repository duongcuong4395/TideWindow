//
//  PurchaseWiringTests.swift
//  TideWindowTests
//
//  G1: the live app shipped `MockPurchaseService`, so everyone was Pro and no
//  test noticed. Each part was tested; what `live()` assembled was not.
//

import Foundation
import StoreKitTest
import Testing
@testable import TideWindow

@Suite("Live wiring — G1")
@MainActor
struct LiveWiringTests {

    private func mocks(in dependencies: AppDependencies) -> [String] {
        Mirror(reflecting: dependencies).children
            .map { String(describing: type(of: $0.value)) }
            .filter { $0.contains("Mock") || $0.contains("FixedClock") }
    }

    /// Checks every dependency, not only the two that were wrong, so the next
    /// one somebody forgets fails here too.
    @Test("The live container holds no mock")
    func liveHoldsNoMock() {
        #expect(mocks(in: .live()).isEmpty)
    }

    /// Guards the guard: if reflection stopped seeing the dependencies, the
    /// test above would pass on anything.
    @Test("The check can see a mock when there is one")
    func theCheckCanFail() {
        #expect(mocks(in: .preview()).contains("MockPurchaseService"))
        #expect(mocks(in: .preview()).contains("MockEntitlementService"))
    }

    @Test("A broken database does not unlock Pro")
    func fallbackKeepsRealPurchases() {
        let dependencies = AppDependencies.inMemoryFallback()
        #expect(dependencies.purchases is StoreKitPurchaseService)
        #expect(dependencies.entitlement is StoreKitEntitlementService)
    }
}

@Suite("Entitlement refresh — R-4.1.1")
@MainActor
struct EntitlementRefreshTests {

    private let now = Date(timeIntervalSince1970: 1_786_000_000)

    private func service(
        cached: Entitlement?, resolve: @escaping @Sendable () async -> Entitlement?
    ) -> StoreKitEntitlementService {
        StoreKitEntitlementService(
            store: InMemoryEntitlementCache(cached.map { ($0, now.addingTimeInterval(-60)) }),
            clock: FixedClock(at: now),
            resolve: resolve
        )
    }

    @Test("Refreshing while StoreKit is unreachable keeps a subscriber Pro")
    func unreachableRefreshKeepsPro() async {
        let service = service(cached: .pro, resolve: { nil })
        let store = EntitlementStore(service: service)
        await store.refresh()
        #expect(store.isPro)
        #expect(await service.current() == .pro, "the cache must survive a failed refresh")
    }

    @Test("Refreshing does not wait out a fresh cache")
    func refreshBypassesFreshCache() async {
        let store = EntitlementStore(service: service(cached: .free, resolve: { .pro }))
        await store.refresh()
        #expect(store.isPro)
    }

    /// Arm and Add Spot ask the service, not the store.
    @Test("A restore reaches the screens that ask the service")
    func restoreReachesTheService() async {
        let service = service(cached: .free, resolve: { .free })
        let viewModel = PaywallViewModel(
            context: .liveActivity, purchases: MockPurchaseService(),
            entitlements: EntitlementStore(service: service)
        )
        await viewModel.restore()
        #expect(await service.current() == .pro)
    }

    @Test("A transaction from outside the app updates every screen")
    func outsideTransactionRefreshes() async {
        actor Answer {
            var value: Entitlement = .free
            func set(_ new: Entitlement) { value = new }
        }
        let answer = Answer()
        let store = EntitlementStore(service: service(cached: nil, resolve: { await answer.value }))
        let purchases = MockPurchaseService()

        await answer.set(.pro)
        purchases.sendTransactionUpdate()
        purchases.finishTransactionUpdates()
        await store.observe(purchases)

        #expect(store.isPro)
    }
}

/// The first tests that run `StoreKitPurchaseService` itself.
///
/// Each purchase is cleared afterwards. The simulator keeps it otherwise, and
/// the app opened there later looks Pro, which is exactly how G1 looked.
@Suite("StoreKit — real service, local products", .serialized)
@MainActor
struct StoreKitServiceTests {

    private let session: SKTestSession

    init() throws {
        session = try SKTestSession(configurationFileNamed: "TideWindow")
        session.resetToDefaultState()
        session.disableDialogs = true
        session.clearTransactions()
    }

    @Test("Both plans load, annual first, with the PRD's prices")
    func plansLoad() async throws {
        let plans = try await StoreKitPurchaseService().plans()
        #expect(plans.map(\.id) == [SubscriptionProductID.annual, SubscriptionProductID.monthly])
        #expect(plans.map(\.displayPrice) == ["$39.99", "$4.99"])
        #expect(plans.map(\.hasIntroductoryOffer) == [true, true])
    }

    @Test("Buying grants Pro, and a refund takes it away")
    func purchaseThenRefund() async throws {
        defer { cleanUp() }
        let service = StoreKitPurchaseService()
        #expect(await StoreKitPurchaseService.currentEntitlement() == .free)

        let monthly = try #require(try await service.plans().last)
        #expect(try await service.purchase(monthly) == .purchased)
        #expect(await StoreKitPurchaseService.currentEntitlement() == .pro)

        let transaction = try #require(session.allTransactions().first)
        try session.refundTransaction(identifier: transaction.identifier)
        #expect(await settles(to: .free))
    }

    @Test("An expired subscription is no longer Pro")
    func expiry() async throws {
        defer { cleanUp() }
        let service = StoreKitPurchaseService()
        let monthly = try #require(try await service.plans().last)
        _ = try await service.purchase(monthly)
        try session.expireSubscription(productIdentifier: monthly.id)
        #expect(await settles(to: .free))
    }

    @Test("A purchase the store refuses is explained on the paywall")
    func refusedPurchaseIsExplained() async throws {
        try await session.setSimulatedError(.generic(.unknown), forAPI: .purchase)
        let viewModel = PaywallViewModel(
            context: .settings, purchases: StoreKitPurchaseService(),
            entitlements: EntitlementStore(service: MockEntitlementService(entitlement: .free))
        )
        await viewModel.load()
        await viewModel.purchase()
        try await session.setSimulatedError(nil, forAPI: .purchase)

        #expect(viewModel.didPurchase == false)
        #expect(viewModel.purchaseMessage == String(localized: "error.subscription.purchase_failed"))
    }

    @Test("Ask to Buy stays pending until it is approved")
    func askToBuy() async throws {
        defer { cleanUp() }
        session.askToBuyEnabled = true
        let service = StoreKitPurchaseService()
        let monthly = try #require(try await service.plans().last)
        #expect(try await service.purchase(monthly) == .pending)
        #expect(await StoreKitPurchaseService.currentEntitlement() == .free)

        let transaction = try #require(session.allTransactions().first)
        try session.approveAskToBuyTransaction(identifier: transaction.identifier)
        #expect(await settles(to: .pro))
    }

    /// Settings outlive the test as well. Ask to Buy left on makes the next
    /// purchase on this simulator pending, and that stuck purchase then fails
    /// this suite for the following runs.
    private func cleanUp() {
        session.clearTransactions()
        session.resetToDefaultState()
    }

    /// The test session applies changes shortly after the call returns.
    private func settles(to expected: Entitlement) async -> Bool {
        for _ in 0..<50 {
            if await StoreKitPurchaseService.currentEntitlement() == expected { return true }
            try? await Task.sleep(for: .milliseconds(100))
        }
        return false
    }
}
