//
//  EntitlementService.swift
//  TideWindow
//
//  Domain layer — interface only. PRD §13.2.
//
//  Declared here at F-001 rather than at F-009 because R-4.1.1 (the free-tier
//  spot cap) is enforced during Add Spot, so F-001 needs to ASK about
//  entitlement long before F-009 implements StoreKit. The protocol is the
//  seam: F-001 codes against it, `MockEntitlementService` satisfies it now, and
//  `StoreKitEntitlementService` slots in at F-009 with no caller changes.
//

import Foundation

protocol EntitlementService: Sendable {
    /// R-4.1.1: a cached value within 24 h is acceptable. If StoreKit cannot be
    /// reached, the last cached entitlement stands; if none was ever cached,
    /// `.free` is the floor. Never blocks the UI on a network round-trip.
    func current() async -> Entitlement
}

/// R-4.1.1 free-tier limit: 3 non-archived spots.
enum EntitlementLimits {
    static let freeSpotCap = 3

    /// Free tier horizon is 7 days; Pro is user-selected up to the CO-OPS
    /// documented 10-year cap (R-4.1.2).
    static let freeHorizonDays = 7
    static let proMaximumHorizonDays = 3650
}
