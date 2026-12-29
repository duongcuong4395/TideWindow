//
//  AppDatabase.swift
//  TideWindow
//
//  Owns the ModelContainer. PRD §8: SwiftData with private CloudKit sync, so
//  spots and rules survive device loss with no server of ours and no GDPR
//  controller obligations.
//

import Foundation
import SwiftData

enum AppDatabase {

    /// The App Group both processes open the store through (§24.2).
    ///
    /// E03-F02's whole premise is that the widget renders from cached
    /// predictions with no network at render time. That is only possible if the
    /// widget can READ what the app wrote, and an extension is a separate
    /// process with its own container — so the store has to move out of the
    /// app's private Documents directory and into shared space.
    static let appGroupIdentifier = "group.com.CuongDD.TideWindow"

    /// Whether the App Group container is actually reachable.
    ///
    /// Checked rather than assumed: the entitlement only takes effect if it is
    /// applied to the binary, and this project builds with
    /// `CODE_SIGNING_ALLOWED: NO`, which is exactly the configuration where an
    /// entitlement can be declared in the repository and absent at runtime.
    /// A store that silently falls back to the private container looks
    /// completely healthy in the app and renders an empty widget forever.
    static var appGroupURL: URL? {
        FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: appGroupIdentifier
        )
    }
    /// Every persisted type. Adding a model here without a migration plan is how
    /// a store becomes unopenable in the field, so this list grows with the
    /// feature that needs it, never ahead of it.
    static let schema = Schema([
        PersistedSpot.self,
        PersistedStation.self,
        PersistedRule.self,
        PersistedWindowOutcome.self,
        PersistedTideWindow.self,
    ])

    /// The app's real container.
    ///
    /// CloudKit is `.automatic`, which syncs only once the app has an iCloud
    /// entitlement. It has none, so the store stays on the device. With one, the
    /// data would go to the user's OWN private database, and
    /// `data_sources.privacy.body` would have to say so.
    static func makeContainer() throws -> ModelContainer {
        let configuration: ModelConfiguration
        if let appGroupURL {
            configuration = ModelConfiguration(
                schema: schema,
                url: appGroupURL.appending(path: "TideWindow.store"),
                cloudKitDatabase: .automatic
            )
        } else {
            // LOUD, not silent. The app keeps working — the user's spots and
            // rules are not held hostage to a widget — but the widget will be
            // permanently empty and this is the only place that knows why.
            AppLogger.data.error(
                "App Group \(appGroupIdentifier, privacy: .public) unavailable; store is app-private and the widget cannot read it"
            )
            configuration = ModelConfiguration(
                schema: schema,
                isStoredInMemoryOnly: false,
                cloudKitDatabase: .automatic
            )
        }
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    /// In-memory container for tests and previews. Never touches disk, never
    /// touches CloudKit, and is destroyed with the test — so a unit test cannot
    /// leak state into the next one or into a real user's store.
    static func makeInMemoryContainer() throws -> ModelContainer {
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: true,
            cloudKitDatabase: .none
        )
        return try ModelContainer(for: schema, configurations: [configuration])
    }
}
