//
//  EntitlementStore.swift
//  TideWindow
//
//  TASK_5.2 — the single source of truth for entitlement.
//
//  Before this, SEVEN places called `EntitlementService.current()` and cached
//  the answer in their own view model: Spots, Settings, Rule Editor, Add Spot,
//  Arm, Windows and the Paywall. `RuleEditorViewModel.load()` even guards on
//  `state == .idle`, so after a purchase it never re-read — a user could buy
//  Pro on the paywall, dismiss it, and find the rule editor behind it still
//  locked, with no way to fix it but relaunching.
//
//  The repositories stay authoritative for DATA. This owns one derived fact
//  that many screens read and one screen changes.
//

import Foundation
import Observation

@Observable
@MainActor
final class EntitlementStore {

    /// R-4.1.1's floor. `.free` until proven otherwise — never optimistic,
    /// because an optimistic `.pro` unlocks Pro features for a free user for
    /// as long as the first check takes.
    private(set) var current: Entitlement = .free

    /// Distinguishes "not asked yet" from "asked, and they are free". A screen
    /// that gates on `.free` before the first check would flash a paywall CTA
    /// at a subscriber.
    private(set) var hasResolved = false

    var isPro: Bool { current == .pro }

    private let service: any EntitlementService

    init(service: any EntitlementService) {
        self.service = service
    }

    /// Called at launch and after any purchase or restore.
    func refresh() async {
        // R-4.1.1 allows a 24-hour cache. After a PURCHASE that cache is
        // exactly wrong, so it is dropped first — otherwise the user who just
        // paid keeps seeing the paywall for up to a day.
        if let cached = service as? StoreKitEntitlementService {
            await cached.invalidate()
        }
        current = await service.current()
        hasResolved = true
    }

    /// Purchases and restores land here so every screen observing this store
    /// updates together — which is the whole point of there being one.
    func apply(_ entitlement: Entitlement) {
        current = entitlement
        hasResolved = true
    }
}
