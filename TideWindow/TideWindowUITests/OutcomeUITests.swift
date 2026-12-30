//
//  OutcomeUITests.swift
//  TideWindowUITests
//
//  G7: "How was it?" comes by itself after a window the user armed.
//

import XCTest

final class OutcomeUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func openAfterAWindow() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-screen", "windows", "-endedWindow"]
        app.launch()
        XCTAssertTrue(app.buttons["Worse than scored"].waitForExistence(timeout: 15))
        return app
    }

    @MainActor
    func testWorseThanScoredOpensTheRule() {
        let app = openAfterAWindow()
        app.buttons["Worse than scored"].tap()
        app.buttons["Save"].tap()

        XCTAssertTrue(app.navigationBars["Rule"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["Worse than scored"].exists)
    }

    @MainActor
    func testSkippedQuestionDoesNotComeBack() {
        let app = openAfterAWindow()
        app.buttons["Skip"].tap()
        let question = app.buttons["Worse than scored"]
        XCTAssertTrue(question.waitForNonExistence(timeout: 5))

        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertFalse(question.waitForExistence(timeout: 4))
    }
}
