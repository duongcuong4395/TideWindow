//
//  PresetDecisionTests.swift
//  TideWindowTests
//
//  The four preset decisions the PO approved on 2026-12-28: the wind cap on
//  `.go`, and what "dawn" means for "Dawn glass-off".
//

import Foundation
import Testing
@testable import TideWindow

@Suite("Preset decisions — R-2.1.1 · R-2.2.2")
struct PresetDecisionTests {

    private let scoring = ScoringUseCaseImpl()
    /// Point Bonita, CA.
    private let coordinate = Coordinate(latitude: 37.8183, longitude: -122.5280)
    /// 2026-06-21 12:00 UTC, 05:00 local, shortly before sunrise.
    private let beforeSunrise = Date(timeIntervalSince1970: 1_782_043_200)

    private func sunrise(near date: Date) throws -> Date {
        try #require(SolarPosition.dawnOverlap(
            of: DateInterval(start: date, duration: 12 * 3600),
            latitude: coordinate.latitude, longitude: coordinate.longitude
        )).start
    }

    private func window(from start: Date, hours: Double, height: Double = -0.2) -> TideWindow {
        TideWindow(
            id: UUID(), spotId: UUID(),
            startAt: start, endAt: start.addingTimeInterval(hours * 3600),
            midHeightMeters: height, score: 0, verdict: .skip,
            confidence: .tideOnly, status: .derived,
            tideFactor: 0, windFactor: 0, conditionFactor: 0,
            rationale: "", scoredAt: .distantPast
        )
    }

    private func sample(in window: TideWindow, gustKnots: Double) -> ForecastSample {
        ForecastSample(
            id: UUID(), validAt: window.startAt.addingTimeInterval(1800),
            windSpeedMps: 1, windGustMps: gustKnots / ScoringUseCaseImpl.metresPerSecondToKnots,
            windFromDegrees: 315, cloudAreaFractionPercent: 0, airTemperatureCelsius: 14,
            expiresAt: window.endAt, fetchedAt: window.startAt
        )
    }

    private func result(_ rule: WindowRule, _ window: TideWindow, gust: Double) -> ScoredResult {
        scoring.score(
            window: window, rule: rule, samples: [sample(in: window, gustKnots: gust)],
            coordinate: coordinate, now: window.startAt
        )
    }

    // MARK: - Wind

    /// Everything but the gust is perfect, so the gust alone decides.
    @Test("Each preset passes through marginal between go and skip", arguments: [
        ("last_of_the_ebb", 16.0, 20.0),
        ("deep_minus_tide", 20.0, 25.0),
        ("dawn_glass_off", 11.0, 14.0),
    ])
    func windBands(key: String, lastGo: Double, cutoff: Double) throws {
        let rule = try #require(RulePresets.rule(for: key))
        let window = window(from: try sunrise(near: beforeSunrise), hours: 1.5)

        // The preset list promises that no threshold is hidden.
        let text = try #require(RulePreset.all.first { $0.key == key }).thresholds
        #expect(text.contains("no Go above \(Int(lastGo)), never above \(Int(cutoff))"))

        #expect(result(rule, window, gust: lastGo).verdict == .go)
        #expect(result(rule, window, gust: lastGo + 0.1).verdict == .marginal)
        #expect(result(rule, window, gust: cutoff - 0.1).verdict == .marginal)
        #expect(result(rule, window, gust: cutoff).verdict == .skip)
    }

    @Test("The wind cap lowers a go and nothing else")
    func capOnlyLowersGo() {
        #expect(scoring.verdict(for: 90, speedFactor: 0.49, confidence: .stale) == .marginal)
        #expect(scoring.verdict(for: 50, speedFactor: 0.49, confidence: .full) == .marginal)
        #expect(scoring.verdict(for: 39, speedFactor: 0.49, confidence: .full) == .skip)
    }

    // MARK: - Dawn

    /// Published sunrise for San Francisco: 05:48 PDT on 21 June, 07:21 PST on
    /// 21 December. Checked against the almanac, not against our own equations.
    @Test("Sunrise matches the published time", arguments: [
        (1_782_043_200.0, 1_782_046_080.0),   // 2026-06-21 12:48 UTC
        (1_797_854_400.0, 1_797_866_460.0),   // 2026-12-21 15:21 UTC
    ])
    func sunriseIsRight(searchFrom: Double, published: Double) throws {
        let found = try sunrise(near: Date(timeIntervalSince1970: searchFrom))
        #expect(abs(found.timeIntervalSince1970 - published) < 5 * 60, "got \(found)")
    }

    /// A six-hour rise centred `offset` hours from sunrise. The preset wants its
    /// middle half: three hours, centred on the same point.
    private func dawnWindows(riseCentredAt offset: Double) throws -> (sunrise: Date, [TideWindow]) {
        let sunrise = try sunrise(near: beforeSunrise)
        let centre = sunrise.addingTimeInterval(offset * 3600)
        let extremes = [(-9.0, ExtremeKind.high), (-3, .low), (3, .high), (9, .low)].map { hours, kind in
            TideExtreme(
                id: UUID(), timestamp: centre.addingTimeInterval(hours * 3600),
                heightMeters: kind == .high ? 1.6 : 0.2, kind: kind,
                datum: "MLLW", fetchedAt: centre
            )
        }
        return (sunrise, TideWindowDerivation().derive(
            extremes: extremes, rule: RulePresets.dawnGlassOff(), spotId: UUID(),
            coordinate: coordinate,
            horizon: DateInterval(start: centre.addingTimeInterval(-86_400), duration: 2 * 86_400)
        ))
    }

    @Test("The dawn window starts at sunrise, not in the dark before it")
    func trimmedToSunrise() throws {
        let (sunrise, windows) = try dawnWindows(riseCentredAt: 0)
        let window = try #require(windows.first)
        #expect(windows.count == 1)
        #expect(window.startAt == sunrise)
        #expect(abs(window.duration - 1.5 * 3600) < 1)
        #expect(result(RulePresets.dawnGlassOff(), window, gust: 5).verdict == .go)
    }

    @Test("The dawn window ends three hours after sunrise")
    func trimmedToThreeHours() throws {
        let (sunrise, windows) = try dawnWindows(riseCentredAt: 3)
        let window = try #require(windows.first)
        #expect(abs(window.endAt.timeIntervalSince(sunrise) - 3 * 3600) < 1)
    }

    @Test("A rise with under 30 minutes of dawn, or none, gives no window",
          arguments: [-1.1, 4.1, 9.0])
    func noDawnNoWindow(offset: Double) throws {
        #expect(try dawnWindows(riseCentredAt: offset).1.isEmpty)
    }

    /// The rule editor's preview scores windows derived under another rule, so
    /// scoring has to refuse them itself.
    @Test("Outside dawn is a skip however good the rest is")
    func outsideDawnIsSkip() throws {
        let noon = window(from: try sunrise(near: beforeSunrise).addingTimeInterval(6 * 3600), hours: 2)
        let rule = RulePresets.dawnGlassOff()
        #expect(result(rule, noon, gust: 2).verdict == .skip)

        let tideOnly = scoring.score(
            window: noon, rule: rule, samples: [], coordinate: coordinate, now: noon.startAt
        )
        #expect(tideOnly.verdict == .skip)
    }

    @Test("The breakdown and the preset text both say dawn")
    func textAgrees() throws {
        #expect(FactorBreakdownView.conditionDetail(RulePresets.dawnGlassOff())
            == "cloud under 40% · first 3 h after sunrise")
        let preset = try #require(RulePreset.all.first { $0.key == "dawn_glass_off" })
        #expect(preset.thresholds.contains("Rising tide, middle half · first 3 h after sunrise"))
    }
}
