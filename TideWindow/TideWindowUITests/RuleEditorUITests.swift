//
//  RuleEditorUITests.swift
//  TideWindowUITests
//
//  G14: a refused save says what is wrong, and a limit can be taken away.
//

import XCTest

final class RuleEditorUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func openEditor(textSize: String = "L") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-screen", "ruleEditor",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategory\(textSize)",
        ]
        app.launch()
        XCTAssertTrue(app.buttons["Save"].waitForExistence(timeout: 10))
        return app
    }

    /// The sample rule has no height limits. Switched on, they are 0 m and 3 m.
    /// In large text, so that the heights are off the screen at the top.
    @MainActor
    func testRefusedSaveShowsWhatIsWrong() {
        let app = openEditor(textSize: "AccessibilityXL")
        for name in ["Lowest height", "Highest height"] {
            let limit = app.switches[name].firstMatch
            for _ in 0..<6 where limit.isHittable == false { app.swipeUp(velocity: .slow) }
            XCTAssertEqual(limit.value as? String, "0", "no limit, so the switch is off")
            limit.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
            XCTAssertEqual(limit.value as? String, "1")
        }

        // After the two gust limits. Held down, a stepper repeats.
        let message = app.staticTexts["The lowest height must be below the highest."]
        let higher = app.buttons.matching(NSPredicate(format: "label == 'Increment'")).element(boundBy: 2)
        for _ in 0..<5 where message.exists == false { higher.press(forDuration: 4) }
        XCTAssertTrue(message.exists, "the lowest is above the highest, and nothing says so")

        for _ in 0..<4 where message.isHittable { app.swipeDown() }
        XCTAssertFalse(message.isHittable)
        app.buttons["Save"].tap()
        let shown = expectation(for: NSPredicate(format: "hittable == true"), evaluatedWith: message)
        wait(for: [shown], timeout: 5)
        XCTAssertTrue(app.buttons["Save"].exists, "a refused save keeps the editor open")
    }

    @MainActor
    func testDirectionCanBeTakenAway() {
        let app = openEditor()
        let clear = app.buttons["Accept any direction"]
        let hint = app.staticTexts["Any direction — drag the dial to prefer one"]
        for _ in 0..<6 where clear.isHittable == false && hint.isHittable == false {
            app.swipeUp(velocity: .slow)
        }
        if hint.exists {
            hint.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: -3)).tap()
            XCTAssertTrue(clear.waitForExistence(timeout: 3))
        }
        clear.tap()
        XCTAssertTrue(hint.waitForExistence(timeout: 3), "the direction is still there")
        XCTAssertFalse(clear.exists)
    }

    /// PRD: changes are given up only through Cancel, which asks first.
    @MainActor
    func testDraggingDownDoesNotLoseChanges() {
        let app = openEditor()
        let limit = app.switches["Lowest height"].firstMatch
        limit.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()

        let bar = app.navigationBars["Rule"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        bar.press(
            forDuration: 0.05, thenDragTo: bar.withOffset(CGVector(dx: 0, dy: 500)),
            withVelocity: .fast, thenHoldForDuration: 0
        )
        XCTAssertFalse(app.buttons["Save"].waitForNonExistence(timeout: 2), "the changes went with the sheet")
        XCTAssertEqual(limit.value as? String, "1")

        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["Discard"].waitForExistence(timeout: 3))
    }
}
