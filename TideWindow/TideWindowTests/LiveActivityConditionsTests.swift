//
//  LiveActivityConditionsTests.swift
//  TideWindowTests
//
//  G8. The Live Activity started with "0.0 m" and "gust 0 kt" and nothing ever
//  replaced them.
//

import Foundation
import Testing
@testable import TideWindow

@MainActor
@Suite("What the Live Activity shows — E03-F01 AC2")
struct LiveActivityConditionsTests {

    private static let epoch = Date(timeIntervalSince1970: 1_786_000_000)

    private let spot = Spot(
        id: UUID(), name: "Bodega Head", latitude: 38.3, longitude: -123.05,
        status: .active, createdAt: epoch, updatedAt: epoch, sortIndex: 0, stationId: "9414290"
    )
    private let tides = MockTidePredictionRepository()
    private let forecast = MockForecastRepository()
    private let activities = MockLiveActivityCoordinator()
    private let window: TideWindow
    private let windows: MockWindowRepository

    init() {
        let start = Self.epoch.addingTimeInterval(3 * 3600)
        window = TideWindow(
            id: UUID(), spotId: spot.id, startAt: start, endAt: start.addingTimeInterval(3 * 3600),
            midHeightMeters: 1, score: 82, verdict: .go, confidence: .full, status: .scored,
            tideFactor: 1, windFactor: 1, conditionFactor: 1, rationale: "", scoredAt: Self.epoch
        )
        windows = MockWindowRepository(windows: [window])
    }

    private func app(hoursLater: Double = 0) -> ArmWindowViewModel {
        ArmWindowViewModel(
            windows: windows, spots: MockSpotRepository(spots: [spot]), activities: activities,
            notifications: MockNotificationScheduler(authorized: true),
            entitlement: MockEntitlementService(entitlement: .pro), stationIndex: MockStationIndex(),
            predictions: tides, forecast: forecast,
            clock: FixedClock(at: Self.epoch.addingTimeInterval(hoursLater * 3600))
        )
    }

    private func shown() async throws -> TideWindowActivityAttributes.ContentState {
        try #require(await activities.conditions(windowId: window.id))
    }

    /// Hourly from the epoch: only the hours the window covers may count.
    private func gusts(_ knots: [Double?]) -> [ForecastSample] {
        var samples = MockForecastRepository.calmDay(from: Self.epoch, hours: knots.count)
        for (hour, value) in knots.enumerated() {
            samples[hour].windGustMps = value.map { $0 / ScoringUseCaseImpl.metresPerSecondToKnots }
            samples[hour].windFromDegrees = Double(hour) * 45
        }
        return samples
    }

    @Test("Arming puts the window's own tide and strongest gust on it")
    func armingShowsRealNumbers() async throws {
        await forecast.setSamples(gusts([40, 40, 40, 11, 17, 12, 9, 40]))

        await app().arm(windowId: window.id)

        let shown = try await shown()
        // The app's own curve at the opening, then the published high itself.
        #expect(shown.heightAtOpenMeters == TideInterpolation.height(
            at: window.startAt, extremes: MockTidePredictionRepository.oneDay()
        ))
        #expect(abs(try #require(shown.heightAtCloseMeters) - 1.8) < 0.001)
        let wind = try #require(shown.wind)
        #expect(wind.knots == 17)
        #expect(wind.fromCompass == WindowsViewModel.compass(180), "from the same hour as the gust")
        #expect(wind.isGust)
        #expect(wind.fetchedAt == Self.epoch)
        #expect(wind.isStale == false)
    }

    /// It counted to the opening LESS the lead time: an hour early by default.
    @Test("The countdown is to the window, not to the reminder")
    func countsToTheWindow() async throws {
        await app().arm(windowId: window.id)
        let started = try #require(await activities.started.first)
        #expect(started.activity.start == window.startAt.addingTimeInterval(-3600))

        let attributes = LiveActivityCoordinator.attributes(
            windowId: started.windowId, spotName: started.spotName, activity: started.activity,
            scoreAtArm: started.scoreAtArm, datum: started.datum
        )
        #expect(attributes.windowStart == window.startAt)
        #expect(attributes.windowEnd == window.endAt)
    }

    @Test("Sustained wind is not called a gust")
    func sustainedWind() async throws {
        await forecast.setSamples(gusts(Array(repeating: nil, count: 8)))
        await app().arm(windowId: window.id)
        #expect(try await shown().wind?.isGust == false)
        #expect(try await shown().wind?.knots == 6)
    }

    @Test("Opening the app again brings a new forecast to it")
    func reopeningUpdates() async throws {
        await app().arm(windowId: window.id)
        await forecast.setSamples(gusts(Array(repeating: 22, count: 8)))

        await app(hoursLater: 1).reconcileOnLaunch()

        #expect(try await shown().wind?.knots == 22)
    }

    @Test("Offline keeps the last forecast, and marks it once it is three hours old")
    func offlineKeepsAndMarks() async throws {
        await app().arm(windowId: window.id)
        let before = try await shown()
        try #require(before.wind != nil)
        await forecast.setError(.forecastUnavailable)
        await tides.setError(.predictionsUnavailable(stationId: "9414290"))

        await app(hoursLater: 2).reconcileOnLaunch()
        #expect(try await shown() == before)

        await app(hoursLater: 4).reconcileOnLaunch()
        var marked = before
        marked.wind?.isStale = true
        #expect(try await shown() == marked)
    }

    @Test("With no forecast it says so, instead of zero")
    func noForecast() async throws {
        await forecast.setError(.forecastUnavailable)
        await app().arm(windowId: window.id)
        #expect(try await shown().wind == nil)
        #expect(try await shown().heightAtOpenMeters != nil, "the tide does not need the forecast")
    }
}
