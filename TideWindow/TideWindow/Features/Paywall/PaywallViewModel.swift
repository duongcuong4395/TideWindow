//
//  PaywallViewModel.swift
//  TideWindow
//
//  E04-F02 AC1–AC6. Zero SwiftUI imports.
//

import Foundation
import Observation

@Observable
@MainActor
final class PaywallViewModel {

    private(set) var state: ViewState<[SubscriptionPlan]> = .idle
    private(set) var selected: SubscriptionPlan?

    /// AC6. The button is disabled from the FIRST tap, and the guard is here
    /// rather than in the View: a disabled button is an affordance, and a
    /// second tap can land in the same frame before SwiftUI re-renders.
    private(set) var isPurchasing = false

    private(set) var didPurchase = false
    private(set) var purchaseError: AppError?

    /// What the paywall shows under the button. Separate from `purchaseError`
    /// because "nothing to restore" and "restore failed" are not failed
    /// purchases and must not read like one.
    private(set) var purchaseMessage: String?

    /// AC1. The paywall always names the feature that triggered it.
    let context: PaywallContext

    private let purchases: any PurchaseService
    private let entitlements: EntitlementStore

    init(
        context: PaywallContext,
        purchases: any PurchaseService,
        entitlements: EntitlementStore
    ) {
        self.context = context
        self.purchases = purchases
        self.entitlements = entitlements
    }

    /// AC1's copy, keyed by what the user was trying to do. A generic "Upgrade
    /// to Pro" makes the user reconstruct why they are seeing this.
    var headline: String {
        switch context {
        case .spotCap:       return String(localized: "paywall.headline.spot_cap")
        case .customRule:    return String(localized: "paywall.headline.custom_rule")
        case .horizon:       return String(localized: "paywall.headline.horizon")
        case .liveActivity:  return String(localized: "paywall.headline.live_activity")
        case .settings:      return String(localized: "paywall.headline.settings")
        }
    }

    func load() async {
        guard state == .idle || state == .error(.networkUnavailable) else { return }
        state = .loading
        do {
            let plans = try await purchases.plans()
            guard plans.isEmpty == false else {
                // AC2: an empty catalogue is a FAILURE state, not an empty
                // state. Rendering a blank product list is the thing the AC
                // explicitly forbids.
                state = .error(.purchaseFailed(underlying: "no products"))
                return
            }
            selected = plans.first
            state = .loaded(plans)
        } catch let error as AppError {
            state = .error(error)
        } catch {
            state = .error(.purchaseFailed(underlying: "\(error)"))
        }
    }

    func retry() async {
        state = .idle
        await load()
    }

    func select(_ plan: SubscriptionPlan) {
        guard isPurchasing == false else { return }
        selected = plan
    }

    /// AC6: exactly one request per intent.
    func purchase() async {
        guard isPurchasing == false, let plan = selected else { return }
        isPurchasing = true
        defer { isPurchasing = false }

        purchaseError = nil
        purchaseMessage = nil
        do {
            switch try await purchases.purchase(plan) {
            case .purchased:
                await refreshEntitlement()
                didPurchase = true
            case .pending:
                // Ask To Buy. Neither a grant nor an error — saying either
                // would be a lie about a decision someone else has to make.
                purchaseError = nil
            case .cancelled:
                // A deliberate dismissal. Showing an error here tells the user
                // they did something wrong when they simply changed their mind.
                break
            }
        } catch let error as AppError {
            purchaseError = error
        } catch {
            purchaseError = .purchaseFailed(underlying: "\(error)")
        }
        purchaseMessage = purchaseError?.errorDescription
    }

    /// AC3.
    func restore() async {
        guard isPurchasing == false else { return }
        isPurchasing = true
        defer { isPurchasing = false }

        purchaseError = nil
        purchaseMessage = nil
        do {
            let entitlement = try await purchases.restore()
            await entitlements.apply(entitlement)
            didPurchase = entitlement == .pro
            if entitlement == .free {
                // Restoring with nothing to restore is not an error, but it
                // must SAY so — a silent no-op leaves the user tapping again.
                let message = String(localized: "paywall.restore.none")
                purchaseError = .purchaseFailed(underlying: message)
                purchaseMessage = message
            }
        } catch let error as AppError {
            purchaseError = error
            purchaseMessage = String(localized: "settings.restore.failed")
        } catch {
            purchaseError = .purchaseFailed(underlying: "\(error)")
            purchaseMessage = String(localized: "settings.restore.failed")
        }
    }

    /// The cache must be dropped after a purchase, or the user who just paid
    /// keeps seeing the paywall until the 24-hour window expires.
    ///
    /// TASK_5.2: refreshing the shared store is what makes the purchase visible
    /// on every OTHER screen — the rule editor behind this sheet, Settings, the
    /// Spots "+" cap. Each of those used to hold its own snapshot.
    private func refreshEntitlement() async {
        await entitlements.refresh()
    }
}
