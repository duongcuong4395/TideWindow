//
//  UserSettingsStore.swift
//  TideWindow
//
//  R-3.1.1's `UserSettings.armLeadMinutes`, and the horizon from R-4.1.2.
//
//  `UserDefaults`, not the Keychain, and deliberately: these are preferences,
//  not secrets. `security.md`'s table puts "non-sensitive settings" in
//  UserDefaults, and putting a lead time in the Keychain would make it
//  unreadable to the widget for no benefit.
//

import Foundation
import Observation

@Observable
@MainActor
final class UserSettingsStore {

    /// R-3.1.1. Read by `ArmWindowViewModel` each time it arms.
    var armLeadMinutes: Int {
        didSet {
            defaults.set(armLeadMinutes, forKey: Keys.armLeadMinutes)
            if armLeadMinutes != oldValue { onLeadMinutesChanged() }
        }
    }

    /// A window may already be armed with the old lead time.
    @ObservationIgnored var onLeadMinutesChanged: () -> Void = {}

    /// R-4.1.2. Free tier is capped at 7 days; Pro chooses up to the CO-OPS
    /// documented maximum. Stored unclamped and clamped at READ time by
    /// entitlement, so a lapsed subscriber's chosen value returns intact when
    /// they resubscribe rather than being silently rewritten to 7.
    var horizonDays: Int {
        didSet { defaults.set(horizonDays, forKey: Keys.horizonDays) }
    }

    private let defaults: UserDefaults

    private enum Keys {
        static let armLeadMinutes = "settings.armLeadMinutes"
        static let horizonDays = "settings.horizonDays"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let storedLead = defaults.integer(forKey: Keys.armLeadMinutes)
        armLeadMinutes = storedLead > 0 ? storedLead : ArmWindowViewModel.defaultLeadMinutes
        let storedHorizon = defaults.integer(forKey: Keys.horizonDays)
        horizonDays = storedHorizon > 0 ? storedHorizon : EntitlementLimits.freeHorizonDays
    }

    /// R-4.1.2 enforced on READ, never by rewriting the stored value.
    func effectiveHorizonDays(for entitlement: Entitlement) -> Int {
        switch entitlement {
        case .free: return min(horizonDays, EntitlementLimits.freeHorizonDays)
        case .pro:  return min(horizonDays, EntitlementLimits.proMaximumHorizonDays)
        }
    }
}
