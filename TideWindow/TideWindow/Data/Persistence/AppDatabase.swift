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
    /// CloudKit is `.automatic`: the data goes to the user's OWN private
    /// database, which is why §20.4 does not declare `PreciseLocation` as
    /// collected — it never reaches us.
    static func makeContainer() throws -> ModelContainer {
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            cloudKitDatabase: .automatic
        )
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
