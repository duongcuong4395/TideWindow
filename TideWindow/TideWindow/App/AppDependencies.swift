//
//  AppDependencies.swift
//  TideWindow
//
//  The DI container. Injected with `@Environment(AppDependencies.self)`.
//
//  Deliberately NOT a singleton (PRD §8): the scoring tests inject a fixed clock
//  and canned station/forecast responses, and a singleton would make that
//  impossible. Every dependency added here must be resolvable to a mock.
//
//  Phase 3 scope: this holds only what exists so far. TASK_3.5 adds the
//  repository and use-case protocols; TASK_3.6 adds KeychainManager, AppLogger
//  and NetworkMonitor. Each arrives as a stored property with a `preview`
//  counterpart below.
//

import Foundation
import Observation

@Observable
@MainActor
final class AppDependencies {
    /// Injected everywhere "now" is needed. See `AppClock` for why this is not
    /// an implementation detail.
    let clock: any AppClock

    init(clock: any AppClock = SystemClock()) {
        self.clock = clock
    }

    /// Container for SwiftUI previews and visual-capture runs: deterministic
    /// clock so a rendered screen is identical across runs, which
    /// `ui-visual-capture.sh --baseline` / `--diff` depends on.
    static func preview(
        at instant: Date = Date(timeIntervalSince1970: 1_786_000_000)
    ) -> AppDependencies {
        AppDependencies(clock: FixedClock(at: instant))
    }
}
