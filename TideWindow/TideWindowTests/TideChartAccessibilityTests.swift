//
//  TideChartAccessibilityTests.swift
//  TideWindowTests
//
//  PRD §19.1 and DP-7: the tide curve can be read without seeing it. It was
//  hidden from VoiceOver. That VoiceOver finds it on screen is checked in
//  TideChartUITests: a unit test has no accessibility tree.
//

import SwiftUI
import Testing
@testable import TideWindow

@Suite("Tide chart accessibility")
@MainActor
struct TideChartAccessibilityTests {

    /// Thursday 6 August 2026, 07:06 in UTC.
    private let start = Date(timeIntervalSince1970: 1_786_000_000)
    private let id = UUID()

    private var tides: [TideExtreme] { MockTidePredictionRepository.oneDay(from: start) }

    private func canvas(onStep: @escaping (Int) -> Void = { _ in }) -> TideCurveCanvas {
        let window = TideWindow(
            id: id, spotId: id, startAt: start.addingTimeInterval(8 * 3600), endAt: start.addingTimeInterval(10 * 3600),
            midHeightMeters: 1, score: 90, verdict: .go, confidence: .full,
            status: .scored, tideFactor: 1, windFactor: 1, conditionFactor: 1,
            rationale: "", scoredAt: start
        )
        return TideCurveCanvas(
            curve: SpotDetailViewModel.curve(from: tides), window: window,
            bracketing: SpotDetailViewModel.bracketing(window, in: tides),
            timeZoneIdentifier: "UTC", readoutAt: window.startAt,
            spokenReadout: "1.4 metres above MLLW", onStep: onStep
        )
    }

    private func time(_ hours: Double) -> String {
        TideCurveCanvas.time(start.addingTimeInterval(hours * 3600), zone: "UTC")
    }

    @Test("A swipe up moves later, a swipe down moves earlier")
    func chartIsAdjustable() {
        var steps: [Int] = []
        let chart = canvas { steps.append($0) }
        chart.adjust(.increment)
        chart.adjust(.decrement)
        #expect(steps == [1, -1])
    }

    @Test("The Audio Graph has every point of the curve, and the two marked tides")
    func audioGraph() throws {
        let descriptor = canvas().chartDescriptor.makeChartDescriptor()
        #expect(descriptor.title == "Tide curve, \(time(8)) to \(time(10)) window")
        let points = try #require(descriptor.series.first).dataPoints
        #expect(points.count == SpotDetailViewModel.curve(from: tides).count)
        #expect(descriptor.series[0].isContinuous)

        let x = try #require(descriptor.xAxis as? AXNumericDataAxisDescriptor)
        #expect(x.valueDescriptionProvider(0).hasPrefix("Thursday"), "got \(x.valueDescriptionProvider(0))")
        let y = try #require(descriptor.yAxis)
        #expect(y.title == "metres above MLLW")
        #expect(y.valueDescriptionProvider(1.234) == "1.2 metres")
        #expect(descriptor.summary == """
        High tide, 1.8 metres above MLLW, predicted, at \(time(6)). \
        Low tide, 0.3 metres above MLLW, predicted, at \(time(12))
        """)
    }
}
