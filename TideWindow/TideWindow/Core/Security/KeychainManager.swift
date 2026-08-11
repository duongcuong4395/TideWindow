//
//  KeychainManager.swift
//  TideWindow
//
//  This app has NO API keys — CO-OPS, MET Norway and Overpass are all key-free
//  (PRD §10.2). The Keychain here protects entitlement state and experiment
//  assignment, not credentials.
//
//  Design constraints taken from swift-security-expert, each with a consequence:
//   • It is an `actor`, not a struct with static methods. Every `SecItem*` call
//     is an IPC round-trip to `securityd` that blocks the calling thread, so it
//     must never run on `@MainActor` (Core Guideline 4).
//   • `kSecAttrAccessible` is always explicit (Guideline 5). The system default
//     `WhenUnlocked` would break the widget and the BGProcessingTask refresh,
//     both of which read the entitlement while the device is locked.
//   • Add-or-update, never delete-then-add (Guideline 6): delete-then-add opens
//     a race window and destroys persistent references.
//   • Every `OSStatus` is switched on exhaustively (Guideline 1). Silently
//     discarding it is the root cause of most Keychain bugs.
//

import Foundation
import Security

/// Every Keychain access goes through a case here. Raw string literals are
/// forbidden throughout the codebase (PRD §10.2).
enum KeychainKey: String, CaseIterable, Sendable {
    /// "free" | "pro" plus expiry. Read at launch, by the widget, and by the
    /// background refresh — hence `AfterFirstUnlock`.
    case cachedEntitlement     = "com.tidewindow.entitlement"
    case entitlementCheckedAt  = "com.tidewindow.entitlementCheckedAt"
    /// Must survive reinstall or the A/B experiment is invalid (§21.3).
    case experimentAssignments = "com.tidewindow.experiments"
    /// Rotating, non-advertising. Never logged alongside a coordinate or a spot
    /// name (§20.2).
    case installIdentifier     = "com.tidewindow.installId"
}

enum KeychainError: Error, Equatable {
    case unexpectedStatus(OSStatus)
    case itemNotFound
    case dataCorrupted
    /// The device is locked and the item's protection class forbids access.
    case interactionNotAllowed
}

actor KeychainManager {

    /// Background-safe and device-bound. Chosen deliberately: the widget's
    /// timeline provider and the BGProcessingTask both need the entitlement
    /// while the screen is locked, and none of these values should migrate to a
    /// new device on restore.
    ///
    /// Computed, not stored: `CFString` is not `Sendable`, so a stored `static
    /// let` is a concurrency error under complete checking. Recomputing hands
    /// back the same immutable global constant with no shared mutable state.
    private static var accessibility: CFString {
        kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
    }

    init() {}

    // MARK: - Write

    func save(_ value: String, for key: KeychainKey) throws {
        guard let data = value.data(using: .utf8) else {
            throw KeychainError.dataCorrupted
        }

        var query = Self.baseQuery(for: key)
        query[kSecValueData as String] = data
        query[kSecAttrAccessible as String] = Self.accessibility

        let status = SecItemAdd(query as CFDictionary, nil)

        switch status {
        case errSecSuccess:
            return
        case errSecDuplicateItem:
            // Add-or-update (Guideline 6). Never delete-then-add.
            try update(data, for: key)
        case errSecInteractionNotAllowed:
            throw KeychainError.interactionNotAllowed
        default:
            throw KeychainError.unexpectedStatus(status)
        }
    }

    private func update(_ data: Data, for key: KeychainKey) throws {
        let query = Self.baseQuery(for: key)
        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: Self.accessibility,
        ]

        let status = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)

        switch status {
        case errSecSuccess:
            return
        case errSecItemNotFound:
            throw KeychainError.itemNotFound
        case errSecInteractionNotAllowed:
            throw KeychainError.interactionNotAllowed
        default:
            throw KeychainError.unexpectedStatus(status)
        }
    }

    // MARK: - Read

    func load(for key: KeychainKey) throws -> String {
        var query = Self.baseQuery(for: key)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)

        switch status {
        case errSecSuccess:
            guard let data = item as? Data,
                  let value = String(data: data, encoding: .utf8) else {
                throw KeychainError.dataCorrupted
            }
            return value
        case errSecItemNotFound:
            throw KeychainError.itemNotFound
        case errSecInteractionNotAllowed:
            throw KeychainError.interactionNotAllowed
        default:
            throw KeychainError.unexpectedStatus(status)
        }
    }

    // MARK: - Delete

    /// Silent by design: deleting something already absent is the desired end
    /// state, not an error worth propagating.
    func delete(for key: KeychainKey) {
        let status = SecItemDelete(Self.baseQuery(for: key) as CFDictionary)

        switch status {
        case errSecSuccess, errSecItemNotFound:
            return
        default:
            AppLogger.security.error(
                "Keychain delete failed for \(key.rawValue, privacy: .public), status \(status, privacy: .public)"
            )
        }
    }

    /// Backs Settings → "Delete all data" (§20.2), which must clear the
    /// SwiftData store, the CloudKit private zone, the Spotlight index and every
    /// Keychain item in one action.
    func deleteAll() {
        for key in KeychainKey.allCases {
            delete(for: key)
        }
    }

    // MARK: - Query construction

    private static func baseQuery(for key: KeychainKey) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key.rawValue,
            // Guideline 7: required on macOS/Catalyst so the query does not
            // silently route to the legacy file-based keychain. Harmless on iOS.
            kSecUseDataProtectionKeychain as String: true,
        ]
    }
}
