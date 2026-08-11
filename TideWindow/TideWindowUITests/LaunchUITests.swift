//
//  LaunchUITests.swift
//  TideWindowUITests
//
//  Phase 2 scaffold. Proves the UI-test target launches the app; the real
//  screen-level assertions arrive with the features in Phase 4.
//

import XCTest

final class LaunchUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testAppLaunches() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertEqual(app.state, .runningForeground)
    }
}
