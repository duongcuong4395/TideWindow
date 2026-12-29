//
//  ArchiveSpotUITests.swift
//  TideWindowUITests
//
//  G19: a spot archived on the Spots tab leaves the Windows tab as well.
//

import XCTest

final class ArchiveSpotUITests: XCTestCase {
    @MainActor
    func testArchivedSpotLeavesTheWindowsTab() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-screen", "windows"]
        app.launch()
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Bodega Head North Jetty'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))

        app.tabBars.buttons["Spots"].tap()
        let spot = app.buttons["Bodega Head North Jetty, Station 9415625"]
        XCTAssertTrue(spot.waitForExistence(timeout: 5))
        spot.swipeLeft()
        app.buttons["Archive"].tap()

        app.tabBars.buttons["Windows"].tap()
        let other = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Tomales Bay Flats'")).firstMatch
        XCTAssertTrue(other.waitForExistence(timeout: 5))
        let gone = expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: row)
        wait(for: [gone], timeout: 5)
    }
}
