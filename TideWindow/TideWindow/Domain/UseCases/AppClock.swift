//
//  AppClock.swift
//  TideWindow
//
//  Domain layer — imports Foundation ONLY. No SwiftUI, no SwiftData.
//
//  PRD §13.2 names this protocol `Clock`. It is `AppClock` here because the
//  Swift standard library already defines `Clock` (SE-0329), and a module-local
//  protocol of the same name shadows it — producing genuinely confusing
//  diagnostics the first time anyone writes `ContinuousClock`. The rename is
//  recorded in CHECKPOINT.md's Architecture Plan; the shape is unchanged.
//
//  Why injection is mandatory rather than convenient: R-2.2.1's post-condition
//  requires that the same inputs always produce the same score, with NO clock
//  read inside the scoring formula. A bare `Date()` anywhere in the scoring path
//  makes UT-202 non-deterministic and the pure-function claim false.
//

import Foundation

/// Supplies "now" to anything that would otherwise call `Date()`.
protocol AppClock: Sendable {
    var now: Date { get }
}

/// Production implementation.
struct SystemClock: AppClock {
    var now: Date { Date() }
}

/// Test implementation — a clock frozen at a chosen instant.
struct FixedClock: AppClock {
    let now: Date

    init(at now: Date) {
        self.now = now
    }
}

/// A clock that can be moved, for testing anything that measures ELAPSED time
/// rather than reading an instant.
///
/// `FixedClock` cannot express "fifteen minutes later", which is exactly what
/// TASK_5.3's foreground decision and R-2.5.2's thresholds are about.
final class MutableClock: AppClock, @unchecked Sendable {
    private let lock = NSLock()
    private var instant: Date

    init(_ instant: Date) { self.instant = instant }

    var now: Date {
        lock.lock(); defer { lock.unlock() }
        return instant
    }

    func advance(by interval: TimeInterval) {
        lock.lock(); defer { lock.unlock() }
        instant = instant.addingTimeInterval(interval)
    }
}
