//
//  MockPurchaseService.swift
//  TideWindow
//
//  Written in the same commit as `StoreKitPurchaseService` (Phase 4 Data rule).
//

import Foundation

actor MockPurchaseService: PurchaseService {
    var plansToReturn: [SubscriptionPlan]
    var errorToThrow: AppError?
    var outcome: PurchaseOutcome = .purchased
    var restoreResult: Entitlement = .pro

    /// AC6 asserts EXACTLY ONE request, so the count is the assertion.
    private(set) var purchaseCallCount = 0
    private(set) var restoreCallCount = 0

    /// Lets a test hold the purchase open while a second tap arrives — without
    /// it, AC6's double-tap cannot be reproduced, because the first call would
    /// always have finished before the second began.
    private var gate: CheckedContinuation<Void, Never>?
    private var isGated = false

    private let updates = AsyncStream.makeStream(of: Void.self)

    init(plans: [SubscriptionPlan] = MockPurchaseService.defaultPlans) {
        self.plansToReturn = plans
    }

    nonisolated func transactionUpdates() -> AsyncStream<Void> { updates.stream }

    /// Stands in for a transaction that arrives from outside the app.
    nonisolated func sendTransactionUpdate() { updates.continuation.yield() }
    nonisolated func finishTransactionUpdates() { updates.continuation.finish() }

    static let defaultPlans: [SubscriptionPlan] = [
        SubscriptionPlan(
            id: SubscriptionProductID.annual, period: .annual,
            displayPrice: "$39.99", hasIntroductoryOffer: true,
            introductoryOfferDescription: "7 days free"
        ),
        SubscriptionPlan(
            id: SubscriptionProductID.monthly, period: .monthly,
            displayPrice: "$4.99", hasIntroductoryOffer: true,
            introductoryOfferDescription: "7 days free"
        ),
    ]

    func setError(_ error: AppError?) { errorToThrow = error }
    func setOutcome(_ outcome: PurchaseOutcome) { self.outcome = outcome }
    func setPlans(_ plans: [SubscriptionPlan]) { plansToReturn = plans }
    func setRestoreResult(_ entitlement: Entitlement) { restoreResult = entitlement }

    func hold() { isGated = true }
    func release() {
        isGated = false
        gate?.resume()
        gate = nil
    }

    func plans() async throws -> [SubscriptionPlan] {
        if let errorToThrow { throw errorToThrow }
        return plansToReturn
    }

    func purchase(_ plan: SubscriptionPlan) async throws -> PurchaseOutcome {
        purchaseCallCount += 1
        if isGated {
            await withCheckedContinuation { gate = $0 }
        }
        if let errorToThrow { throw errorToThrow }
        return outcome
    }

    func restore() async throws -> Entitlement {
        restoreCallCount += 1
        if let errorToThrow { throw errorToThrow }
        return restoreResult
    }
}
