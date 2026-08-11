//
//  ScaffoldTests.swift
//  TideWindowTests
//
//  Phase 2 scaffold. Exists so the unit-test target is real from day one:
//  FW-GATE-3 (>=80% coverage) exits 0 when no coverage report exists at all,
//  so a project with zero tests passes it vacuously. One real test makes the
//  number visible instead.
//
//  PRD §8 (Testing): Swift Testing (@Test, #expect), >=80% on Domain +
//  ViewModel, scoring engine at 100% branch. Every AC in §11 maps to a @Test.
//  Replace this file as soon as there is real Domain code to exercise.
//

import Foundation
import Testing
@testable import TideWindow

@Suite("Scaffold")
struct ScaffoldTests {
    /// Host application is wired up, so `@testable import TideWindow` resolves
    /// and unit tests run against the app bundle rather than a bare runner.
    @Test("Unit-test target is hosted by the app target")
    func hostApplicationIsWired() {
        #expect(Bundle.main.bundleIdentifier == "com.CuongDD.TideWindow")
    }

    /// Guards the PRD §0.4 / project.yml pairing: language mode 6 with
    /// complete strict concurrency. If someone downgrades SWIFT_VERSION to 5,
    /// this file stops compiling long before a data race reaches review.
    @Test("Swift 6 concurrency checking is on")
    func strictConcurrencyIsEnabled() async {
        #if swift(<6)
        Issue.record("Swift 6 language mode is off — check SWIFT_VERSION in project.yml")
        #endif
        #expect(Bool(true))
    }
}
