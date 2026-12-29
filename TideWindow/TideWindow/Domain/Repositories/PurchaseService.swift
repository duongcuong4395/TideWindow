//
//  PurchaseService.swift
//  TideWindow
//
//  E04-F02. Domain layer — interface only, no StoreKit import.
//
//  The seam exists so the paywall's logic can be tested without StoreKit, which
//  cannot be driven from a unit test: `Product.products(for:)` needs either App
//  Store Connect or a StoreKit configuration file and a running store session.
//  AC2 (offline), AC3 (restore) and AC6 (double-tap) are all logic, and all
//  three would be untestable behind a direct StoreKit dependency.
//

import Foundation

/// One purchasable plan. Deliberately not StoreKit's `Product` — that type is
/// not constructible in a test, so exposing it would make every path that
/// touches a price untestable.
struct SubscriptionPlan: Equatable, Sendable, Identifiable {
    enum Period: String, Equatable, Sendable { case monthly, annual }

    let id: String
    let period: Period
    /// Already localised by StoreKit. AC5 requires the price be SHOWN, and
    /// formatting a price ourselves is how apps end up displaying the wrong
    /// currency — StoreKit knows the storefront and we do not.
    let displayPrice: String
    /// AC5: the terms must state the period and any introductory offer.
    let hasIntroductoryOffer: Bool
    let introductoryOfferDescription: String?
}

enum PurchaseOutcome: Equatable, Sendable {
    case purchased
    case pending
    /// The user dismissed the sheet. NOT an error — showing an error for a
    /// deliberate cancel tells the user they did something wrong.
    case cancelled
}

protocol PurchaseService: Sendable {
    func plans() async throws -> [SubscriptionPlan]
    func purchase(_ plan: SubscriptionPlan) async throws -> PurchaseOutcome
    /// AC3. Returns the entitlement in force afterwards.
    func restore() async throws -> Entitlement
    /// One element for each verified transaction that arrives outside
    /// `purchase(_:)`. It carries no value: the listener re-reads the
    /// entitlement, so there is one place that decides who is Pro.
    nonisolated func transactionUpdates() -> AsyncStream<Void>
}
