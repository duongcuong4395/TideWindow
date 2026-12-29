//
//  SpotDetailRefreshUITests.swift
//  TideWindowUITests
//
//  G4: the detail screen follows what the user changes on it, without leaving
//  and coming back.
//

import XCTest

final class SpotDetailRefreshUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func launch(_ screen: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-screen", screen]
        app.launch()
        return app
    }

    @MainActor
    func testArmButtonFollowsArming() {
        let app = launch("spotDetail")
        let arm = app.buttons["Arm Window"]
        XCTAssertTrue(arm.waitForExistence(timeout: 10))
        arm.tap()

        let disarm = app.buttons["Disarm"]
        XCTAssertTrue(disarm.waitForExistence(timeout: 5), "armed, but the button still offers to arm")
        disarm.tap()
        XCTAssertTrue(arm.waitForExistence(timeout: 5), "disarmed, but the button did not change back")
    }

    /// From the Windows list, because its windows are worked out by the real
    /// derivation and scoring. The ones `-screen spotDetail` opens are written
    /// by hand and never rescored.
    @MainActor
    func testRuleEditReachesTheScreen() {
        let app = launch("windows")
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Bodega Head North Jetty'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()

        let oldScore = app.buttons["100, score, Go"]
        XCTAssertTrue(oldScore.waitForExistence(timeout: 10))
        oldScore.tap()
        app.buttons["Edit this rule"].tap()

        // The first stepper is the comfortable gust: from 12 kt to 7, under the
        // sample forecast's 9.
        let less = app.buttons.matching(NSPredicate(format: "label == 'Decrement'")).firstMatch
        XCTAssertTrue(less.waitForExistence(timeout: 5))
        for _ in 0..<5 { less.tap() }
        app.buttons["Save"].tap()

        let score = app.buttons.matching(NSPredicate(format: "label CONTAINS ', score, '")).firstMatch
        let changed = expectation(
            for: NSPredicate(format: "exists == true AND NOT label BEGINSWITH '100,'"), evaluatedWith: score
        )
        wait(for: [changed], timeout: 8)

        score.tap()
        let wind = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS 'under 7 knots'")).firstMatch
        XCTAssertTrue(wind.waitForExistence(timeout: 5), "the breakdown still shows the old rule")
    }
}
