//
//  StoreKitPurchaseService.swift
//  TideWindow
//
//  E04-F02. StoreKit 2, on-device verification only (§10.2: no receipt server
//  in V1).
//

import Foundation
import StoreKit

enum SubscriptionProductID {
    static let monthly = "com.CuongDD.TideWindow.pro.monthly"
    static let annual  = "com.CuongDD.TideWindow.pro.annual"
    static let all = [monthly, annual]
}

actor StoreKitPurchaseService: PurchaseService {

    func plans() async throws -> [SubscriptionPlan] {
        do {
            let products = try await Product.products(for: SubscriptionProductID.all)
            // Annual first: AC5 wants the terms legible, and the cheaper
            // per-month option leading is the honest ordering.
            return products
                .map(Self.plan(from:))
                .sorted { $0.period == .annual && $1.period != .annual }
        } catch {
            // AC2: the paywall must say "Can't reach the App Store" with a
            // Retry, never render a blank product list. Distinguishing the
            // failure from an empty catalogue is what makes that possible.
            throw AppError.purchaseFailed(underlying: "products unavailable")
        }
    }

    func purchase(_ plan: SubscriptionPlan) async throws -> PurchaseOutcome {
        guard let product = try? await Product.products(for: [plan.id]).first else {
            throw AppError.purchaseFailed(underlying: "product unavailable")
        }

        let result: Product.PurchaseResult
        do {
            result = try await product.purchase()
        } catch {
            throw AppError.purchaseFailed(underlying: "\(error)")
        }

        switch result {
        case .success(let verification):
            // On-device verification. An `.unverified` transaction is a
            // FAILURE, not a purchase: honouring it would grant Pro to anyone
            // who can forge a transaction, which on-device-only validation
            // makes trivially cheap for an attacker.
            guard case .verified(let transaction) = verification else {
                throw AppError.purchaseFailed(underlying: "unverified transaction")
            }
            await transaction.finish()
            return .purchased
        case .pending:
            // Ask To Buy, or an SCA challenge. Not a failure and not a grant —
            // telling the user either would be wrong.
            return .pending
        case .userCancelled:
            return .cancelled
        @unknown default:
            throw AppError.purchaseFailed(underlying: "unknown purchase result")
        }
    }

    func restore() async throws -> Entitlement {
        try? await AppStore.sync()
        return await Self.currentEntitlement()
    }

    nonisolated func transactionUpdates() -> AsyncStream<Void> {
        AsyncStream { continuation in
            let task = Task {
                for await result in Transaction.updates {
                    // Same rule as `purchase(_:)`: unverified grants nothing.
                    guard case .verified(let transaction) = result else { continue }
                    // Unfinished transactions are delivered again every launch.
                    await transaction.finish()
                    continuation.yield()
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    /// The single source of truth for "is this user Pro right now", read from
    /// StoreKit's own verified entitlements.
    static func currentEntitlement() async -> Entitlement {
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            guard SubscriptionProductID.all.contains(transaction.productID) else { continue }
            // `revocationDate` covers refunds and family-sharing removal —
            // without this check a refunded subscription still reads as Pro.
            if transaction.revocationDate == nil { return .pro }
        }
        return .free
    }

    private static func plan(from product: Product) -> SubscriptionPlan {
        let period: SubscriptionPlan.Period =
            product.id == SubscriptionProductID.annual ? .annual : .monthly
        let offer = product.subscription?.introductoryOffer
        return SubscriptionPlan(
            id: product.id,
            period: period,
            displayPrice: product.displayPrice,
            hasIntroductoryOffer: offer != nil,
            introductoryOfferDescription: offer.map { intro in
                String(
                    format: String(localized: "paywall.intro.format"),
                    intro.period.value, Self.unitName(intro.period.unit)
                )
            }
        )
    }

    private static func unitName(_ unit: Product.SubscriptionPeriod.Unit) -> String {
        switch unit {
        case .day:   return String(localized: "period.day")
        case .week:  return String(localized: "period.week")
        case .month: return String(localized: "period.month")
        case .year:  return String(localized: "period.year")
        @unknown default: return String(localized: "period.day")
        }
    }
}
