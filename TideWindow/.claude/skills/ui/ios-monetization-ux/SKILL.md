---
name: ios-monetization-ux
description: >
  iOS monetization UX patterns for subscriptions, paywalls, and in-app purchases.
  Use when building subscription offer screens, paywall designs, purchase flows,
  trial experiences, or win-back campaigns. Covers psychological pricing patterns,
  StoreKit 2 integration, and conversion optimization.
---

# iOS Monetization UX — Paywalls & Subscriptions

## Paywall Architecture Decision Matrix

| App type | Recommended pattern | Reasoning |
|---|---|---|
| Utility / Productivity | Hard gate after trial | Users understand value before paying |
| Social / Content | Soft gate (some free, premium unlocks more) | Reduces friction, viral growth |
| Gaming | Consumables + cosmetics | Players pay for progress/expression |
| Professional tools | Annual subscription prominent | High LTV users prefer annual |
| New app, unproven value | 7-day free trial, then hard gate | Lets users experience value first |

## Paywall View Pattern

```swift
@Observable @MainActor
final class PaywallViewModel {
    var products: [Product] = []
    var selectedProduct: Product?
    var isLoading = false
    var purchaseState: PurchaseState = .idle

    enum PurchaseState { case idle, purchasing, success, error(String) }

    func loadProducts(ids: [String]) async {
        isLoading = true
        defer { isLoading = false }
        products = (try? await Product.products(for: ids)) ?? []
        // Pre-select annual (best value) by default
        selectedProduct = products.first(where: { $0.id.contains("annual") }) ?? products.first
    }

    func purchase() async {
        guard let product = selectedProduct else { return }
        purchaseState = .purchasing
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                guard case .verified(let transaction) = verification else {
                    purchaseState = .error("Verification failed"); return
                }
                await transaction.finish()
                purchaseState = .success
            case .userCancelled:
                purchaseState = .idle
            case .pending:
                purchaseState = .idle  // Ask Mama required
            @unknown default:
                purchaseState = .idle
            }
        } catch {
            purchaseState = .error(error.localizedDescription)
        }
    }

    func restorePurchases() async {
        try? await AppStore.sync()
    }
}

struct PaywallView: View {
    @State private var vm = PaywallViewModel()
    @Environment(\.dismiss) private var dismiss
    let productIds: [String]
    let onSuccess: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // 1. Hero — emotionally compelling value prop
                PaywallHeroSection()

                // 2. Feature list — concrete benefits (NOT feature names)
                PaywallFeaturesSection()

                // 3. Product selector — prominent annual, clear pricing
                ProductSelectorSection(products: vm.products, selected: $vm.selectedProduct)

                // 4. Social proof
                TestimonialsSection()

                // 5. CTA — strong action verb
                PurchaseCTASection(vm: vm)

                // 6. Legal / restore (small, not prominent)
                LegalFooter(onRestore: { Task { await vm.restorePurchases() } })
            }
        }
        .task { await vm.loadProducts(ids: productIds) }
        .onChange(of: vm.purchaseState) { _, state in
            if case .success = state { onSuccess() }
        }
    }
}
```

## Product Selector (Conversion-Optimized)
```swift
struct ProductSelectorSection: View {
    let products: [Product]
    @Binding var selected: Product?

    var body: some View {
        VStack(spacing: 12) {
            ForEach(products, id: \.id) { product in
                ProductOptionRow(product: product, isSelected: selected?.id == product.id) {
                    selected = product
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                }
            }
        }
        .padding()
    }
}

struct ProductOptionRow: View {
    let product: Product
    let isSelected: Bool
    let onSelect: () -> Void

    // Show annual savings vs monthly
    var savingsText: String? {
        guard product.id.contains("annual"),
              let monthlyPrice = monthlyPriceEquivalent else { return nil }
        return "Save 40%"  // Calculate from actual prices
    }

    var body: some View {
        Button(action: onSelect) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(product.displayName)
                        .font(.headline)
                    Text(product.displayPrice + (product.id.contains("annual") ? "/year" : "/month"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if let savings = savingsText {
                    Text(savings)
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(.green, in: .capsule)
                }
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? .tint : .secondary)
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? Color.tint.opacity(0.1) : Color(.secondarySystemBackground))
                    .stroke(isSelected ? Color.tint : .clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
        .animation(.spring(response: 0.25), value: isSelected)
    }
}
```

## CTA Psychology
```swift
// ✅ EFFECTIVE CTA patterns:
"Start Free Trial"      // Emphasizes free, reduces friction
"Get Premium Access"    // Benefit-oriented, not cost-focused
"Unlock Everything"     // FOMO + completeness
"Continue for Free"     // If trial available

// ❌ AVOID:
"Subscribe"             // Transactional, feels like obligation
"Buy"                   // Feels permanent, scary
"Pay Now"               // Emphasizes cost

// Free trial CTA with date
var trialCTA: String {
    guard let trialDays = product.subscription?.introductoryOffer?.period.value else {
        return "Get Premium"
    }
    return "Try Free for \(trialDays) Days"
}

// Subtitle below CTA (reduce anxiety)
Text("Cancel anytime. No commitment.")
    .font(.caption)
    .foregroundStyle(.secondary)
```

## StoreKit 2 — Full Service with Transaction Listener
Merged from the former `advanced/ios-monetization-ux` (duplicate skill name,
consolidated 2026-07-05 — see root `CHANGELOG.md` v24.6 entry). Use this
`StoreService` as the injected `@Environment` dependency; `PaywallViewModel`
above is fine for a quick screen but doesn't listen for external transaction
updates (e.g. Ask to Buy approval, renewal from Settings).

```swift
@Observable @MainActor
final class StoreService {
    var products: [Product] = []
    var purchasedProductIDs: Set<String> = []
    var isLoading = false
    private var updateListenerTask: Task<Void, Error>?

    static let productIDs = ["com.app.pro.monthly", "com.app.pro.annual", "com.app.lifetime"]

    init() { updateListenerTask = listenForTransactions() }
    deinit { updateListenerTask?.cancel() }

    func loadProducts() async {
        isLoading = true
        defer { isLoading = false }
        do {
            products = try await Product.products(for: Self.productIDs).sorted { $0.price < $1.price }
            await updatePurchasedProducts()
        } catch {
            Logger.store.error("Failed to load products: \(error.localizedDescription, privacy: .public)")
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
        case .userCancelled, .pending: return false
        @unknown default: return false
        }
    }

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified: throw StoreError.failedVerification
        case .verified(let transaction): return transaction
        }
    }

    // Catches renewals, Ask-to-Buy approvals, and refunds that happen
    // outside the purchase() call — without this, `isPro` can silently
    // go stale until next cold launch.
    private func listenForTransactions() -> Task<Void, Error> {
        Task.detached {
            for await result in Transaction.updates {
                if let transaction = try? self.checkVerified(result) {
                    await self.updatePurchasedProducts()
                    await transaction.finish()
                }
            }
        }
    }

    func restorePurchases() async throws {
        try await AppStore.sync()
        await updatePurchasedProducts()
    }

    @MainActor
    private func updatePurchasedProducts() async {
        for await result in Transaction.currentEntitlements {
            if let transaction = try? checkVerified(result) {
                purchasedProductIDs.insert(transaction.productID)
            }
        }
    }

    func hasAccess(to productID: String) -> Bool { purchasedProductIDs.contains(productID) }
    var isPro: Bool { !purchasedProductIDs.intersection(Self.productIDs).isEmpty }
}
```

## Free Trial Display Text Helper
```swift
extension Product {
    /// "Free for 7 days, then $9.99/month" — never bury trial terms, Apple
    /// review will reject paywalls that hide the post-trial price.
    var subscriptionDisplayPrice: String {
        guard let sub = subscription else { return displayPrice }
        if let intro = sub.introductoryOffer, intro.paymentMode == .freeTrial {
            return "Free for \(intro.period.debugDescription), then \(displayPrice)/\(sub.subscriptionPeriod.debugDescription)"
        }
        return "\(displayPrice)/\(sub.subscriptionPeriod.debugDescription)"
    }
}
```

## StoreKit 2 Integration Checklist
```swift
// In your App.swift / on main actor
.storeKitTaskModifier { taskState in
    // Handle subscription status changes
}

// Verify entitlement before showing premium content
func checkEntitlement(productId: String) async -> Bool {
    for await result in Transaction.currentEntitlements {
        if case .verified(let transaction) = result,
           transaction.productID == productId {
            return true
        }
    }
    return false
}
```

## Paywall UX Checklist
```
□ Hero section communicates emotional benefit, not technical features
□ Annual plan pre-selected (highest revenue, usually best value)
□ Savings percentage shown for annual vs monthly
□ Free trial prominently displayed if available (reduces purchase anxiety)
□ "Cancel anytime" visible near CTA
□ Restore Purchases option accessible (App Review requirement)
□ Privacy Policy + Terms links present (App Review requirement)
□ Loading state while products fetch (skeleton, not spinner)
□ Error state if StoreKit unavailable (offline, payment blocked)
□ Success animation + haptic when purchase completes
□ Paywall dismissible (cannot trap users — App Review violation)
□ Promotional offer shown to churned subscribers (win-back)
□ Family sharing configured if appropriate
□ Ask to Buy handled gracefully (pending state)
```
