//
//  SpotDetailViewModelTests.swift
//  TideWindowTests
//
//  E02-F03 · E02-F02 AC11. The signature screen's logic, which was at 0%
//  coverage — 135 lines, never exercised, on the screen the design vocabulary
//  calls the Signature Moment.
//

import Foundation
import Testing
@testable import TideWindow

@Suite("Spot Detail view model — E02-F03", .serialized)
@MainActor
struct SpotDetailViewModelTests {

    private let now = Date(timeIntervalSince1970: 1_786_000_000)

    /// R-1.2.2: the datum travels WITH the extreme, never hardcoded at a
    /// display site.
    private func extreme(at date: Date, height: Double, kind: ExtremeKind) -> TideExtreme {
        TideExtreme(
            id: UUID(), timestamp: date, heightMeters: height,
            kind: kind, datum: "MLLW", fetchedAt: now
        )
    }

    private func spot() -> Spot {
        Spot(
            id: UUID(), name: "Bodega Head North Jetty",
            latitude: 38.3033, longitude: -123.0553,
            status: .active, createdAt: now, updatedAt: now,
            sortIndex: 0, stationId: "9415625"
        )
    }

    private func window(_ spotId: UUID, startsInHours: Double, id: UUID = UUID()) -> TideWindow {
        let start = now.addingTimeInterval(startsInHours * 3600)
        return TideWindow(
            id: id, spotId: spotId, startAt: start,
            endAt: start.addingTimeInterval(7200),
            midHeightMeters: 1.0, score: 82, verdict: .go, confidence: .full,
            status: .scored, tideFactor: 1, windFactor: 0.8, conditionFactor: 1,
            rationale: "Falling tide, gust 9 kt from NW", scoredAt: now
        )
    }

    private func makeViewModel(
        spot: Spot, windows: [TideWindow]
    ) -> SpotDetailViewModel {
        makeViewModel(spot: spot, store: MockWindowRepository(windows: windows))
    }

    private func makeViewModel(
        spot: Spot, store: MockWindowRepository,
        predictions: MockTidePredictionRepository = MockTidePredictionRepository(),
        forecast: MockForecastRepository = MockForecastRepository()
    ) -> SpotDetailViewModel {
        SpotDetailViewModel(
            spots: MockSpotRepository(spots: [spot]),
            windows: store,
            rules: MockRuleRepository(rules: [spot.id: RulePresets.lastOfTheEbb()]),
            stationIndex: MockStationIndex(),
            predictions: predictions,
            forecast: forecast,
            clock: FixedClock(at: now)
        )
    }

    // MARK: - Refresh (G4)

    /// The window is armed in the store, whatever the network is doing.
    @Test("Arming with NOAA and the forecast down still reaches the screen")
    func refreshFollowsArmingOffline() async throws {
        let subject = spot()
        let shown = window(subject.id, startsInHours: 2)
        let store = MockWindowRepository(windows: [shown])
        let predictions = MockTidePredictionRepository(
            extremes: MockTidePredictionRepository.oneDay(from: now)
        )
        let forecast = MockForecastRepository(samples: MockForecastRepository.calmDay(from: now, hours: 48))
        let viewModel = makeViewModel(
            spot: subject, store: store, predictions: predictions, forecast: forecast
        )
        await viewModel.load(spotId: subject.id, focusWindow: nil)
        let before = try #require(viewModel.state.value)
        try #require(before.samples.isEmpty == false && before.curve.isEmpty == false)

        try await store.setStatus(.armed, forWindow: shown.id)
        await forecast.setError(.forecastUnavailable)
        await viewModel.refresh(spotId: subject.id)
        #expect(viewModel.state.value?.samples == before.samples, "the wind already shown stays")

        await predictions.setError(.forecastUnavailable)
        await viewModel.refresh(spotId: subject.id)
        #expect(viewModel.state.value?.window.status == .armed)
        #expect(viewModel.state.value?.curve == before.curve)

        try await store.setStatus(.scored, forWindow: shown.id)
        await viewModel.refresh(spotId: subject.id)
        #expect(viewModel.state.value?.window.status == .scored)
    }

    @Test("Arming reaches the screen, and the scrub stays where it was")
    func refreshFollowsArming() async throws {
        let subject = spot()
        let shown = window(subject.id, startsInHours: 20)
        let store = MockWindowRepository(windows: [window(subject.id, startsInHours: 2), shown])
        let viewModel = makeViewModel(spot: subject, store: store)
        await viewModel.load(spotId: subject.id, focusWindow: shown.id)
        let scrub = shown.startAt.addingTimeInterval(600)
        viewModel.scrubbedAt = scrub

        try await store.setStatus(.armed, forWindow: shown.id)
        await viewModel.refresh(spotId: subject.id)

        #expect(viewModel.state.value?.window.id == shown.id, "still the window the user opened")
        #expect(viewModel.state.value?.window.status == .armed)
        #expect(viewModel.scrubbedAt == scrub)
    }

    @Test("A window the new rule no longer makes gives way to the next one")
    func refreshLeavesAVoidedWindow() async throws {
        let subject = spot()
        let voided = window(subject.id, startsInHours: 2)
        let next = window(subject.id, startsInHours: 20)
        let store = MockWindowRepository(windows: [voided, next])
        let viewModel = makeViewModel(spot: subject, store: store)
        await viewModel.load(spotId: subject.id, focusWindow: voided.id)
        viewModel.scrubbedAt = voided.startAt

        try await store.setStatus(.voided, forWindow: voided.id)
        await viewModel.refresh(spotId: subject.id)

        #expect(viewModel.state.value?.window.id == next.id)
        #expect(viewModel.scrubbedAt == nil, "that instant belonged to the other chart")
    }

    @Test("A refresh that fails leaves the screen as it was")
    func failedRefreshKeepsTheScreen() async {
        let subject = spot()
        let store = MockWindowRepository(windows: [window(subject.id, startsInHours: 2)])
        let viewModel = makeViewModel(spot: subject, store: store)
        await viewModel.load(spotId: subject.id, focusWindow: nil)
        let before = viewModel.state

        await store.setError(.dataInvalidated(reason: "store"))
        await viewModel.refresh(spotId: subject.id)

        #expect(viewModel.state == before)
    }

    @Test("A spot opened before its first windows fills in when they are saved")
    func refreshFillsAnEmptyScreen() async throws {
        let subject = spot()
        let store = MockWindowRepository()
        let viewModel = makeViewModel(spot: subject, store: store)
        await viewModel.load(spotId: subject.id, focusWindow: nil)
        try #require(viewModel.state == .empty)

        let first = window(subject.id, startsInHours: 2)
        try await store.upsert([first], forSpot: subject.id)
        await viewModel.refresh(spotId: subject.id)

        #expect(viewModel.state.value?.window.id == first.id)
    }

    // MARK: - Window resolution

    /// The most ordinary path into this screen: tapped from the Spots list with
    /// no particular window in mind. Returning nil here rendered the EMPTY
    /// state on a spot that has windows — a defect a capture caught once
    /// already.
    @Test("With no focused window, the next upcoming one is shown")
    func resolvesTheNextUpcomingWindow() async {
        let subject = spot()
        let past = window(subject.id, startsInHours: -5)
        let next = window(subject.id, startsInHours: 2)
        let later = window(subject.id, startsInHours: 20)

        let viewModel = makeViewModel(spot: subject, windows: [past, later, next])
        await viewModel.load(spotId: subject.id, focusWindow: nil)

        guard case .loaded(let content) = viewModel.state else {
            Issue.record("expected loaded, got \(viewModel.state)")
            return
        }
        #expect(content.window.id == next.id, "the NEXT window that has not ended")
    }

    /// E02-F02 AC11: a deep link naming a window that has already ended still
    /// lands on content — the user is scrolled to the next one rather than
    /// dropped on an error.
    @Test("A focused window that exists is the one shown")
    func honoursTheFocusedWindow() async {
        let subject = spot()
        let next = window(subject.id, startsInHours: 2)
        let target = window(subject.id, startsInHours: 20)

        let viewModel = makeViewModel(spot: subject, windows: [next, target])
        await viewModel.load(spotId: subject.id, focusWindow: target.id)

        guard case .loaded(let content) = viewModel.state else {
            Issue.record("expected loaded, got \(viewModel.state)")
            return
        }
        #expect(content.window.id == target.id)
    }

    /// A spot with no windows at all is the EMPTY state, not an error. It
    /// happens legitimately — a spot added minutes ago, before the first
    /// refresh.
    @Test("A spot with no windows is empty, not an error")
    func noWindowsIsEmpty() async {
        let subject = spot()
        let viewModel = makeViewModel(spot: subject, windows: [])
        await viewModel.load(spotId: subject.id, focusWindow: nil)
        #expect(viewModel.state == .empty)
    }

    /// R-2.2.1: the rule is loaded alongside the window because the factor
    /// breakdown restates the user's OWN thresholds. A spot with no rule yet
    /// falls back rather than failing the whole screen.
    @Test("The rule travels with the content")
    func ruleTravelsWithContent() async {
        let subject = spot()
        let viewModel = makeViewModel(spot: subject, windows: [window(subject.id, startsInHours: 2)])
        await viewModel.load(spotId: subject.id, focusWindow: nil)

        guard case .loaded(let content) = viewModel.state else {
            Issue.record("expected loaded")
            return
        }
        #expect(content.rule.presetKey == RulePresets.lastOfTheEbb().presetKey)
    }

    /// `load()` guards on `.idle`, so a second call must not refetch — the
    /// screen is rebuilt by SwiftUI more often than it is navigated to.
    @Test("Loading twice does not re-enter")
    func loadIsIdempotent() async {
        let subject = spot()
        let viewModel = makeViewModel(spot: subject, windows: [window(subject.id, startsInHours: 2)])
        await viewModel.load(spotId: subject.id, focusWindow: nil)
        let first = viewModel.state
        await viewModel.load(spotId: subject.id, focusWindow: nil)
        #expect(viewModel.state == first)
    }

    // MARK: - Curve

    /// §5.4's teaching moment: the curve is sampled at CO-OPS's own 6-minute
    /// continuous-prediction interval, so the rendered resolution matches the
    /// data source rather than one invented for the screen.
    @Test("The curve is sampled at the prediction interval")
    func curveUsesThePredictionInterval() {
        let extremes = [
            extreme(at: now, height: 0.2, kind: .low),
            extreme(at: now.addingTimeInterval(6 * 3600), height: 1.8, kind: .high),
        ]
        let curve = SpotDetailViewModel.curve(from: extremes)

        #expect(curve.count > 1)
        let gaps = Set(zip(curve, curve.dropFirst()).map { $1.time.timeIntervalSince($0.time) })
        #expect(gaps == [SpotDetailViewModel.curveInterval])
        // Fritsch–Carlson is monotone, so an interpolated curve between two
        // extremes can never overshoot them.
        #expect(curve.allSatisfy { $0.heightMeters >= 0.2 - 0.001 && $0.heightMeters <= 1.8 + 0.001 })
    }

    @Test("An empty extreme list yields an empty curve rather than crashing")
    func emptyExtremesYieldEmptyCurve() {
        #expect(SpotDetailViewModel.curve(from: []).isEmpty)
    }

    /// §5.4: the two PUBLISHED extremes either side are shown with their real
    /// times, so the user can see the window was derived rather than asserted.
    @Test("Bracketing picks the published extremes either side of the window")
    func bracketingPicksEitherSide() {
        let subject = spot()
        let target = window(subject.id, startsInHours: 3)
        let extremes = [
            extreme(at: now, height: 1.8, kind: .high),
            extreme(at: now.addingTimeInterval(2 * 3600), height: 0.3, kind: .low),
            extreme(at: now.addingTimeInterval(9 * 3600), height: 1.9, kind: .high),
        ]

        let bracketing = SpotDetailViewModel.bracketing(target, in: extremes)
        #expect(bracketing.count == 2)
        #expect(bracketing[0].timestamp <= target.startAt)
        #expect(bracketing[1].timestamp >= target.endAt)
    }

    // MARK: - Scrubbing

    /// A scrub that runs off the edge must stop at the last real datum rather
    /// than extrapolate one — the curve is published data, and past its ends
    /// the app has nothing to show.
    @Test("Scrubbing clamps to the curve's own span")
    func scrubClampsToTheCurve() async {
        let subject = spot()
        let viewModel = makeViewModel(spot: subject, windows: [window(subject.id, startsInHours: 2)])
        await viewModel.load(spotId: subject.id, focusWindow: nil)

        guard case .loaded(let content) = viewModel.state, let first = content.curve.first,
              let last = content.curve.last
        else {
            Issue.record("expected a loaded curve")
            return
        }

        #expect(viewModel.clampedScrub(first.time.addingTimeInterval(-99_999), content: content) == first.time)
        #expect(viewModel.clampedScrub(last.time.addingTimeInterval(99_999), content: content) == last.time)
        let inside = first.time.addingTimeInterval(600)
        #expect(viewModel.clampedScrub(inside, content: content) == inside)
    }

    /// §0.5.2's linked readout: ONE scrub position drives height, gust and
    /// direction together. Returning one struct is what keeps them from
    /// disagreeing about the time they describe.
    @Test("The readout describes a single instant")
    func readoutIsLinked() async {
        let subject = spot()
        let viewModel = makeViewModel(spot: subject, windows: [window(subject.id, startsInHours: 2)])
        await viewModel.load(spotId: subject.id, focusWindow: nil)

        guard case .loaded(let content) = viewModel.state, let point = content.curve.first else {
            Issue.record("expected a loaded curve")
            return
        }
        let readout = viewModel.readout(at: point.time, content: content)
        #expect(readout.time == point.time)
        #expect(abs(readout.heightMeters - point.heightMeters) < 0.001)
    }

    // MARK: - G33: a number belongs to the time written under it

    /// `load` with four days of tides and wind, and the window `hours` from now.
    private func loaded(
        windowIn hours: Double, samples: [ForecastSample]? = nil
    ) async throws -> (SpotDetailViewModel, SpotDetailContent) {
        let subject = spot()
        let tides = (0..<20).map { index in
            extreme(
                at: now.addingTimeInterval(Double(index - 2) * 6 * 3600),
                height: index.isMultiple(of: 2) ? 0.2 : 1.8, kind: index.isMultiple(of: 2) ? .low : .high
            )
        }
        let viewModel = SpotDetailViewModel(
            spots: MockSpotRepository(spots: [subject]),
            windows: MockWindowRepository(windows: [window(subject.id, startsInHours: hours)]),
            rules: MockRuleRepository(rules: [:]),
            stationIndex: MockStationIndex(),
            predictions: MockTidePredictionRepository(extremes: tides),
            forecast: MockForecastRepository(
                samples: samples ?? MockForecastRepository.calmDay(from: now, hours: 96)
            ),
            clock: FixedClock(at: now)
        )
        await viewModel.load(spotId: subject.id, focusWindow: nil)
        return (viewModel, try #require(viewModel.state.value))
    }

    @Test("Three days ahead, the screen opens on the window, not on today's clock")
    func opensOnADistantWindow() async throws {
        let (viewModel, content) = try await loaded(windowIn: 72)
        try #require(content.curve.first.map { $0.time > now } == true, "now is off the chart")
        #expect(viewModel.readoutTime(in: content) == content.window.startAt)
    }

    @Test("When the chart includes now, it opens on now; a scrub wins over both")
    func opensOnNow() async throws {
        let (viewModel, content) = try await loaded(windowIn: 3)
        #expect(viewModel.readoutTime(in: content) == now)
        let touched = now.addingTimeInterval(1800)
        viewModel.scrubbedAt = touched
        #expect(viewModel.readoutTime(in: content) == touched)
    }

    @Test("VoiceOver steps by half an hour and stops at the ends of the chart")
    func stepsThroughTheChart() async throws {
        let (viewModel, content) = try await loaded(windowIn: 72)
        viewModel.step(1, in: content)
        #expect(viewModel.scrubbedAt == content.window.startAt.addingTimeInterval(1800))
        viewModel.step(-2, in: content)
        #expect(viewModel.scrubbedAt == content.window.startAt.addingTimeInterval(-1800))
        viewModel.step(1000, in: content)
        #expect(viewModel.scrubbedAt == content.curve.last?.time)
        viewModel.step(-1000, in: content)
        #expect(viewModel.scrubbedAt == content.curve.first?.time)
    }

    @Test("The whole chart has its own wind, not the window's")
    func windAcrossTheChart() async throws {
        let (viewModel, content) = try await loaded(windowIn: 36)
        for point in [content.curve[2], content.curve[content.curve.count - 3]] {
            let nearest = try #require(content.samples.map { abs($0.validAt.timeIntervalSince(point.time)) }.min())
            #expect(nearest <= 1800, "no forecast within half an hour of \(point.time)")
            #expect(viewModel.readout(at: point.time, content: content).gustKnots != nil)
        }
    }

    @Test("Past the end of the forecast there is no wind to show")
    func noBorrowedWind() async throws {
        let short = MockForecastRepository.calmDay(from: now.addingTimeInterval(30 * 3600), hours: 9)
        let (viewModel, content) = try await loaded(windowIn: 36, samples: short)
        let last = try #require(short.last?.validAt)
        #expect(viewModel.readout(at: last.addingTimeInterval(2 * 3600), content: content).gustKnots != nil)
        #expect(viewModel.readout(at: last.addingTimeInterval(4 * 3600), content: content).gustKnots == nil)
    }
}
