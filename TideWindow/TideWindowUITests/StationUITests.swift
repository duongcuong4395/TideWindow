//
//  StationUITests.swift
//  TideWindowUITests
//
//  G7: both station screens existed and neither could be opened.
//

import XCTest

final class StationUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func openSpotDetail() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-screen", "spotDetail"]
        app.launch()
        return app
    }

    @MainActor
    private func stationLine(_ id: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "· \(id) ·")).firstMatch
    }

    @MainActor
    func testStationLineOpensWhereTheTidesComeFrom() {
        let app = openSpotDetail()
        let line = stationLine("9415625", in: app)
        XCTAssertTrue(line.waitForExistence(timeout: 10))
        line.tap()

        let done = app.buttons["Done"]
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        done.tap()
        XCTAssertTrue(done.waitForNonExistence(timeout: 5))
    }

    @MainActor
    func testChangedStationIsOnTheScreenAfterGoingBack() {
        let app = openSpotDetail()
        let change = app.buttons["Change station"]
        XCTAssertTrue(change.waitForExistence(timeout: 10))
        change.tap()

        let other = app.buttons.matching(NSPredicate(format: "label CONTAINS '9415469'")).firstMatch
        XCTAssertTrue(other.waitForExistence(timeout: 5))
        other.tap()
        app.navigationBars.buttons.firstMatch.tap()

        XCTAssertTrue(stationLine("9415469", in: app).waitForExistence(timeout: 10))
    }
}
