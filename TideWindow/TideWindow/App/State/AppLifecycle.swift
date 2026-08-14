//
//  AppLifecycle.swift
//  TideWindow
//
//  TASK_5.3 — scene phase and cold start.
//
//  Before this the app observed `scenePhase` NOWHERE. Two consequences, both
//  real:
//
//  1. `ArmWindowViewModel.reconcileOnLaunch()` — whose own documentation says
//     "reconciling on launch is the only chance to catch it" — was called only
//     from `SpotDetailView.task`. A user who force-quit with a window armed and
//     reopened to the Windows tab never reconciled, so the system kept
//     rendering a Live Activity counting down to a window the app had no record
//     of, until they happened to open that spot.
//
//  2. Returning to the foreground after hours showed whatever was on screen
//     when the app was backgrounded. R-2.5.2 marks a forecast stale after 3 h
//     and re-caps the verdict after 12 h — but only when something re-derives.
//     Nothing did.
//

import Foundation
import Observation

@Observable
@MainActor
final class AppLifecycle {

    /// How long the app can be away before returning counts as "come back to
    /// fresh data" rather than "resume what I was doing".
    ///
    /// Deliberately shorter than R-2.5.2's 3 h staleness threshold: the point
    /// is to re-derive BEFORE the user reads a stale number, not after.
    static let refreshAfterBackgroundedFor: TimeInterval = 15 * 60

    private(set) var lastBackgrounded: Date?

    private let clock: any AppClock

    init(clock: any AppClock = SystemClock()) {
        self.clock = clock
    }

    func didEnterBackground() {
        lastBackgrounded = clock.now
    }

    /// - Returns: whether the caller should re-derive rather than resume.
    ///
    /// A pure decision, so the rule is testable without a scene.
    func shouldRefreshOnForeground() -> Bool {
        guard let lastBackgrounded else { return false }
        let away = clock.now.timeIntervalSince(lastBackgrounded)
        // A negative interval means the clock moved backwards; treat it as a
        // long absence rather than trusting it, which is the same call
        // `StoreKitEntitlementService` makes about its cache.
        return away < 0 || away >= Self.refreshAfterBackgroundedFor
    }

    func didBecomeActive() {
        lastBackgrounded = nil
    }
}
