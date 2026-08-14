//
//  StoreKitEntitlementService.swift
//  TideWindow
//
//  E04-F02 AC2 · R-4.1.1 — the cached entitlement.
//
//  "A cached value within 24 h is acceptable. If StoreKit cannot be reached the
//  last cached entitlement stands; if none was ever cached, `.free` is the
//  floor. Never blocks the UI on a network round-trip."
//
//  The cache is what makes the app usable on a plane. Without it a Pro user
//  offline is indistinguishable from a free one — and R-4.1.3's downgrade would
//  archive their spots because the network was down.
//

import Foundation

actor StoreKitEntitlementService: EntitlementService {

    /// R-4.1.1's own wording.
    static let maximumCacheAge: TimeInterval = 24 * 3600

    private let store: any EntitlementCache
    private let clock: any AppClock
    private let resolve: @Sendable () async -> Entitlement?

    /// - Parameter resolve: returns `nil` when StoreKit could not be reached at
    ///   all. That is NOT the same as returning `.free`: one means "we do not
    ///   know", the other means "we asked and they are not subscribed", and
    ///   collapsing them is what strands a paying user offline.
    init(
        store: any EntitlementCache = KeychainEntitlementCache(),
        clock: any AppClock = SystemClock(),
        resolve: @escaping @Sendable () async -> Entitlement? = {
            await StoreKitPurchaseService.currentEntitlement()
        }
    ) {
        self.store = store
        self.clock = clock
        self.resolve = resolve
    }

    func current() async -> Entitlement {
        if let cached = await freshCachedValue() { return cached }

        guard let resolved = await resolve() else {
            // AC2: StoreKit unreachable. Honour the last cached value at ANY
            // age — a stale Pro is right far more often than a wrong `.free`,
            // and `.free` here would trigger R-4.1.3's archive.
            return await store.read()?.entitlement ?? .free
        }

        await store.write(resolved, at: clock.now)
        return resolved
    }

    /// Called after a purchase or restore so the UI does not wait out the
    /// 24-hour window to notice the user just paid.
    func invalidate() async {
        await store.clear()
    }

    private func freshCachedValue() async -> Entitlement? {
        guard let cached = await store.read() else { return nil }
        let age = clock.now.timeIntervalSince(cached.checkedAt)
        // A negative age means the clock moved backwards (time zone change,
        // manual set). Treat it as stale rather than trusting it forever.
        guard age >= 0, age < Self.maximumCacheAge else { return nil }
        return cached.entitlement
    }
}

/// The cache seam. Extracted so AC2 can be tested — the Keychain is an actor
/// doing IPC to `securityd`, and a unit test that exercised it would be testing
/// the system, not this policy.
protocol EntitlementCache: Sendable {
    func read() async -> (entitlement: Entitlement, checkedAt: Date)?
    func write(_ entitlement: Entitlement, at date: Date) async
    func clear() async
}

struct KeychainEntitlementCache: EntitlementCache {
    private let keychain = KeychainManager()

    func read() async -> (entitlement: Entitlement, checkedAt: Date)? {
        guard let raw = try? await keychain.load(for: .cachedEntitlement),
              let entitlement = Entitlement(rawValue: raw),
              let stamp = try? await keychain.load(for: .entitlementCheckedAt),
              let seconds = TimeInterval(stamp)
        else { return nil }
        return (entitlement, Date(timeIntervalSince1970: seconds))
    }

    func write(_ entitlement: Entitlement, at date: Date) async {
        try? await keychain.save(entitlement.rawValue, for: .cachedEntitlement)
        try? await keychain.save(
            String(date.timeIntervalSince1970), for: .entitlementCheckedAt
        )
    }

    func clear() async {
        await keychain.delete(for: .cachedEntitlement)
        await keychain.delete(for: .entitlementCheckedAt)
    }
}

/// In-memory, for tests and previews.
actor InMemoryEntitlementCache: EntitlementCache {
    private var stored: (entitlement: Entitlement, checkedAt: Date)?

    init(_ stored: (entitlement: Entitlement, checkedAt: Date)? = nil) {
        self.stored = stored
    }

    func read() async -> (entitlement: Entitlement, checkedAt: Date)? { stored }
    func write(_ entitlement: Entitlement, at date: Date) async {
        stored = (entitlement, date)
    }
    func clear() async { stored = nil }
}
