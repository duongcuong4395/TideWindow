//
//  TideChartUITests.swift
//  TideWindowUITests
//
//  PRD §19.1: the tide chart is an element VoiceOver can reach and move through.
//

import XCTest

final class TideChartUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testChartIsReadAndFollowsTheScrub() {
        let app = XCUIApplication()
        app.launchArguments = ["-screen", "spotDetail"]
        app.launch()

        let chart = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH 'Tide curve, '")).firstMatch
        XCTAssertTrue(chart.waitForExistence(timeout: 10), "the chart is hidden from VoiceOver")
        XCTAssertTrue(chart.label.hasSuffix(" window"), chart.label)

        let before = chart.value as? String ?? ""
        XCTAssertTrue(before.contains("metres above MLLW, predicted, at "), "got '\(before)'")
        XCTAssertTrue(before.contains(" knots from "), "got '\(before)'")

        chart.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5)).tap()
        let moved = expectation(for: NSPredicate(format: "value != %@", before), evaluatedWith: chart)
        wait(for: [moved], timeout: 5)
    }
}
