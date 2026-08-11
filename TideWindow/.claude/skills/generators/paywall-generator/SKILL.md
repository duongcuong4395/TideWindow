---
name: paywall-generator
description: >
  Generate a production-ready StoreKit 2 paywall screen for iOS apps: product
  fetching, purchase flow, restore purchases, subscription status, and
  trial-eligibility handling. Use when the user asks to add a paywall,
  subscription screen, in-app purchase flow, or "make my free feature premium".
  Added 2026-07 based on comparative audit vs. rshankras/claude-code-apple-skills
  (generators category) — this framework had monetization *strategy* skills
  (ios-monetization-ux) but no code generator for the paywall screen itself.
---

# Paywall Generator (StoreKit 2)

## When to use this vs. `ios-monetization-ux`
- `ios-monetization-ux` (`.claude/skills/ui/ios-monetization-ux/`) → pricing strategy,
  tier design, trial length, psychology of the offer.
- **This skill** → the actual Swift code: `Product` fetching, `Transaction`
  verification, purchase/restore UI, entitlement state.
Use both together: strategy first, then this skill to implement it.

## Core architecture

```swift
// Domain/Entities/SubscriptionTier.swift
enum SubscriptionTier: String, CaseIterable {
    case monthly = "com.yourapp.premium.monthly"
    case yearly = "com.yourapp.premium.yearly"
    case lifetime = "com.yourapp.premium.lifetime"
}

// Data/Repositories/StoreKitRepository.swift
import StoreKit

@Observable
final class StoreKitRepository {
    private(set) var products: [Product] = []
    private(set) var purchasedProductIDs: Set<String> = []
    private var updateListenerTask: Task<Void, Error>?

    var isPremium: Bool { !purchasedProductIDs.isEmpty }

    init() {
        updateListenerTask = listenForTransactions()
        Task { await loadProducts() }
    }

    deinit { updateListenerTask?.cancel() }

    func loadProducts() async {
        do {
            products = try await Product.products(for: SubscriptionTier.allCases.map(\.rawValue))
        } catch {
            // Surface via a typed AppError, not a raw print — see Core/Error
        }
    }

    func purchase(_ product: Product) async throws -> Bool {
        let result = try await product.purchase()
        switch result {
        case .success(let verification):
            let transaction = try checkVerified(verification)
            await updatePurchasedProducts()
            await transaction.finish()
            return true
        case .userCancelled, .pending:
            return false
        @unknown default:
            return false
        }
    }

    func restorePurchases() async throws {
        try await AppStore.sync()
        await updatePurchasedProducts()
    }

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified: throw StoreError.failedVerification
        case .verified(let safe): return safe
        }
    }

    private func updatePurchasedProducts() async {
        var ids: Set<String> = []
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result, transaction.revocationDate == nil {
                ids.insert(transaction.productID)
            }
        }
        purchasedProductIDs = ids
    }

    private func listenForTransactions() -> Task<Void, Error> {
        Task.detached { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result {
                    await self?.updatePurchasedProducts()
                    await transaction.finish()
                }
            }
        }
    }
}

enum StoreError: LocalizedError {
    case failedVerification
    var errorDescription: String? {
        switch self {
        case .failedVerification: "This purchase could not be verified."
        }
    }
}
```

## Paywall View checklist (cross-reference `ux-hig-enforcement.md`)

```
□ Loading state while products fetch (never show a blank/frozen paywall)
□ Price shown from Product.displayPrice — NEVER hardcode currency/price
□ "Restore Purchases" button always visible, not buried in settings-only
□ Trial eligibility checked via product.subscription?.isEligibleForIntroOffer
□ Terms of Use + Privacy Policy links present (App Store Review requirement)
□ Purchase errors surfaced as actionable copy, not raw StoreKit error text
□ Dismiss path that doesn't feel punishing (emotion-design: no dark patterns)
```

## Sandbox testing
```bash
xcrun simctl launch booted com.yourapp.bundleid \
  -StoreKitConfigurationFile Configuration.storekit
```
Use a local `.storekit` configuration file (Xcode → File → New → StoreKit
Configuration File) for offline testing before touching App Store Connect.

## Notes
- Never implement your own receipt validation — `Transaction.currentEntitlements`
  is the StoreKit 2 source of truth.
- For cross-checking real subscription state against App Store Connect, pair
  this with `.claude/skills/release/asc-revenuecat-catalog-sync/` if using
  RevenueCat, or `asc-submission-health` for pre-release IAP validation.
