//
//  SpotDetailViewModel.swift
//  TideWindow
//
//  E02-F03 — the signature-moment screen, promoted into M1 because F-004
//  (P0) puts the Arm CTA here (§15.4) and could not be completed without it.
//
//  Zero SwiftUI imports. The curve is produced here as plain points so the
//  Canvas has nothing to compute at draw time, and so the interpolation is
//  testable without a View.
//

import Foundation
import Observation

/// One sample of the rendered curve. Plain values — `Canvas` maps them to
/// points, and the mapping is the View's only arithmetic.
struct CurvePoint: Equatable, Sendable {
    let time: Date
    let heightMeters: Double
}

/// Everything the screen shows for one window.
struct SpotDetailContent: Equatable, Sendable {
    let spot: Spot
    let station: Station?
    var window: TideWindow
    /// The rule the window was scored against. The factor breakdown restates
    /// the user's OWN thresholds (§0.5.4) — without it the sheet could only
    /// show arithmetic, not the rule that produced it.
    var rule: WindowRule
    let curve: [CurvePoint]
    /// The two published extremes bracketing the window. §5.4 teaching moment:
    /// the curve always shows them labelled, so the user can see the derivation
    /// rather than being asked to trust it.
    let bracketing: [TideExtreme]
    let samples: [ForecastSample]

    /// R-1.1.1: shown inline in the header. The station is up to 40 km away and
    /// the user is entitled to know how far.
    var stationDistanceMeters: Double? {
        guard let station else { return nil }
        return GreatCircle.distanceMeters(
            from: Coordinate(latitude: spot.latitude, longitude: spot.longitude),
            to: Coordinate(latitude: station.latitude, longitude: station.longitude)
        )
    }
}

@Observable
@MainActor
final class SpotDetailViewModel {

    private(set) var state: ViewState<SpotDetailContent> = .idle

    /// The scrubber position. `nil` until the user touches the chart; see
    /// `readoutTime(in:)` for what is shown until then.
    var scrubbedAt: Date?

    /// AC11 (E02-F02): set when the user arrived from a deep link to a window
    /// that had already ended, so the screen can say "That window has passed"
    /// instead of silently showing a different one.
    var linkedWindowHasPassed = false

    /// The window the screen was opened for, until one is on it.
    private var focusWindow: UUID?
    private var latestFetch = 0

    private let spots: any SpotRepository
    private let windows: any WindowRepository
    private let rules: any RuleRepository
    private let stationIndex: any StationIndex
    private let predictions: any TidePredictionRepository
    private let forecast: any ForecastRepository
    private let clock: any AppClock

    init(
        spots: any SpotRepository,
        windows: any WindowRepository,
        rules: any RuleRepository,
        stationIndex: any StationIndex,
        predictions: any TidePredictionRepository,
        forecast: any ForecastRepository,
        clock: any AppClock = SystemClock()
    ) {
        self.spots = spots
        self.windows = windows
        self.rules = rules
        self.stationIndex = stationIndex
        self.predictions = predictions
        self.forecast = forecast
        self.clock = clock
    }

    // MARK: - Loading

    func load(spotId: UUID, focusWindow windowId: UUID?) async {
        guard state == .idle else { return }
        state = .loading
        self.focusWindow = windowId
        await fetch(spotId: spotId)
    }

    /// Re-reads the window on screen after it was armed, disarmed or rescored.
    /// Quiet: no skeleton, the scrub stays where it was, and a failure leaves
    /// what is already shown.
    ///
    /// - Parameter rescoring: new scores are still being worked out, and another
    ///   refresh follows when they are saved.
    func refresh(spotId: UUID, rescoring: Bool = false) async {
        guard state != .idle else { return }
        await fetch(spotId: spotId, rescoring: rescoring)
    }

    private func fetch(spotId: UUID, rescoring: Bool = false) async {
        latestFetch += 1
        let fetch = latestFetch
        let shown = state.value?.window.id

        // The store first: whether the window is armed must not wait for NOAA
        // or the forecast, nor be lost when they fail.
        if var content = state.value, let window = try? await liveWindow(content.window.id) {
            content.window = window
            content.rule = (try? await rules.rule(forSpot: spotId)) ?? content.rule
            guard fetch == latestFetch else { return }
            state = .loaded(content)
        }

        // Bound to another station: this chart is another place's tide, and a
        // wrong time is worse than none.
        if let content = state.value, let spot = try? await spots.fetch(id: spotId),
           spot.stationId != content.spot.stationId {
            guard fetch == latestFetch else { return }
            state = .loading
            scrubbedAt = nil
        }

        let outcome = await content(
            spotId: spotId, windowId: shown ?? focusWindow, rescoring: rescoring
        )
        // A later change is already being read. Its answer is the newer one.
        guard fetch == latestFetch else { return }

        switch outcome {
        case .error where state != .loading:
            return
        case .loaded(let content) where shown != nil && content.window.id != shown:
            // Another window, so another chart: the old instant may be off it.
            scrubbedAt = nil
        default:
            break
        }
        state = outcome
    }

    private func content(
        spotId: UUID, windowId: UUID?, rescoring: Bool
    ) async -> ViewState<SpotDetailContent> {
        do {
            let spot = try await spots.fetch(id: spotId)
            let station = try await station(for: spot)

            guard let window = try await resolveWindow(windowId, spot: spot) else {
                guard try await hasOutdatedWindows(spot) else { return .empty }
                return rescoring
                    ? .loading
                    : .error(.predictionsUnavailable(stationId: spot.stationId ?? ""))
            }

            // §12h either side, so the curve shows the window in context rather
            // than cropped to its own edges — the bracketing extremes are the
            // point.
            let extremes = try await predictions.extremes(
                stationId: spot.stationId ?? "",
                from: window.startAt.addingTimeInterval(-12 * 3600),
                to: window.endAt.addingTimeInterval(12 * 3600)
            )

            // The whole chart, because every point on it can be scrubbed to.
            let samples = (try? await forecast.samples(
                latitude: spot.forecastLatitude, longitude: spot.forecastLongitude,
                covering: DateInterval(
                    start: min(window.forecastSpan.start, extremes.first?.timestamp ?? .distantFuture),
                    end: max(window.forecastSpan.end, extremes.last?.timestamp ?? .distantPast)
                )
            )) ?? (state.value?.window.id == window.id ? state.value?.samples : nil) ?? []

            return .loaded(
                SpotDetailContent(
                    spot: spot, station: station, window: window,
                    rule: (try? await rules.rule(forSpot: spotId)) ?? RulePresets.fallback,
                    curve: Self.curve(from: extremes),
                    bracketing: Self.bracketing(window, in: extremes),
                    samples: samples
                )
            )
        } catch let error as AppError {
            return .error(error)
        } catch {
            return .error(.validationFailed(field: "spotDetail", reason: "\(error)"))
        }
    }

    /// A deep link names a window; opening the screen without one shows the next
    /// one. AC11's expired case still lands HERE — the flag is what tells the
    /// user why they are looking at a different window than the one they tapped.
    private func resolveWindow(_ windowId: UUID?, spot: Spot) async throws -> TideWindow? {
        if let windowId, let window = try await liveWindow(windowId),
           window.scoredAt >= spot.updatedAt { return window }
        // No focused window — reached from the Spots list, or the linked window
        // is gone. Fall back to the NEXT window that has not ended, which is
        // also AC11's "scrolled to the next window" behaviour. Returning nil
        // here rendered the empty state on the most ordinary path into this
        // screen, which the first capture showed plainly.
        let all = try await windows.windows(forSpot: spot.id)
            .filter { $0.status.isTerminal == false && $0.scoredAt >= spot.updatedAt }
        let now = clock.now
        return all.first { $0.endAt > now } ?? all.last
    }

    /// Windows still ahead that were scored before the spot was last edited. They
    /// are the old station's, and the new one has not replaced them.
    private func hasOutdatedWindows(_ spot: Spot) async throws -> Bool {
        let now = clock.now
        return try await windows.windows(forSpot: spot.id).contains {
            $0.status.isTerminal == false && $0.scoredAt < spot.updatedAt && $0.endAt > now
        }
    }

    /// A completed or voided window is kept only as a record. It is over, or the
    /// tide it was made from is gone, so it is not one to show or to arm.
    private func liveWindow(_ id: UUID) async throws -> TideWindow? {
        guard let window = try await windows.window(id: id), window.status.isTerminal == false else { return nil }
        return window
    }

    private func station(for spot: Spot) async throws -> Station? {
        guard let stationId = spot.stationId else { return nil }
        return try? await stationIndex.station(id: stationId)
    }

    // MARK: - Curve

    /// Sampled every 6 minutes, which is CO-OPS's own continuous-prediction
    /// interval — so the rendered curve has the same resolution as the data
    /// source rather than a resolution invented for the screen.
    static let curveInterval: TimeInterval = 360

    /// `TideInterpolation` is already a static enum with the Fritsch–Carlson
    /// implementation — climbing the minimalism ladder stopped at rung 2. A
    /// protocol wrapper here would exist only to be mocked, and there is nothing
    /// to mock: the interpolation is a pure function already under test.
    static func curve(from extremes: [TideExtreme]) -> [CurvePoint] {
        guard let first = extremes.first, let last = extremes.last else { return [] }

        var points: [CurvePoint] = []
        var t = first.timestamp
        while t <= last.timestamp {
            if let height = TideInterpolation.height(at: t, extremes: extremes) {
                points.append(CurvePoint(time: t, heightMeters: height))
            }
            t = t.addingTimeInterval(curveInterval)
        }
        return points
    }

    /// The two published extremes the window sits between. §5.4: they are shown
    /// with their published times and heights, because the window is DERIVED
    /// from them and the user is being taught that.
    static func bracketing(_ window: TideWindow, in extremes: [TideExtreme]) -> [TideExtreme] {
        let before = extremes.last { $0.timestamp <= window.startAt }
        let after = extremes.first { $0.timestamp >= window.endAt }
        return [before, after].compactMap { $0 }
    }

    // MARK: - Scrubbing

    /// The linked readout — one scrub position drives tide, wind and gust
    /// together (§0.5.2, borrowed from Windy). Returning one struct rather than
    /// three lookups is what keeps them linked: they cannot disagree about the
    /// time they describe.
    struct Readout: Equatable {
        let time: Date
        let heightMeters: Double
        let gustKnots: Int?
        let windFromCompass: String?
    }

    /// The instant the readouts describe: where the user scrubbed to, or now, or
    /// the start of the window when the chart does not reach today.
    func readoutTime(in content: SpotDetailContent) -> Date {
        if let scrubbedAt { return scrubbedAt }
        guard let first = content.curve.first?.time, let last = content.curve.last?.time,
              now >= first, now <= last
        else { return content.window.startAt }
        return now
    }

    func readout(at date: Date, content: SpotDetailContent) -> Readout {
        let height = content.curve
            .min { abs($0.time.timeIntervalSince(date)) < abs($1.time.timeIntervalSince(date)) }?
            .heightMeters ?? 0

        // Half of the widest step reaches every instant between two forecast
        // times. Further than that is past the end of the forecast, and the wind
        // there is unknown rather than whatever came last.
        let sample = content.samples
            .min { abs($0.validAt.timeIntervalSince(date)) < abs($1.validAt.timeIntervalSince(date)) }
            .flatMap {
                abs($0.validAt.timeIntervalSince(date)) <= TideWindow.widestForecastStep / 2 ? $0 : nil
            }

        return Readout(
            time: date,
            heightMeters: height,
            gustKnots: sample.map {
                Int((($0.windGustMps ?? $0.windSpeedMps) * ScoringUseCaseImpl.metresPerSecondToKnots).rounded())
            },
            windFromCompass: sample.map { WindowsViewModel.compass($0.windFromDegrees) }
        )
    }

    /// VoiceOver's scrub: one swipe is half an hour.
    static let scrubStep: TimeInterval = 1800

    func step(_ steps: Int, in content: SpotDetailContent) {
        scrubbedAt = clampedScrub(
            readoutTime(in: content).addingTimeInterval(Double(steps) * Self.scrubStep), content: content
        )
    }

    /// Clamped to the curve's own span: a scrub gesture that runs off the edge
    /// must stop at the last real datum rather than extrapolate one.
    func clampedScrub(_ date: Date, content: SpotDetailContent) -> Date {
        guard let first = content.curve.first?.time,
              let last = content.curve.last?.time
        else { return date }
        return min(max(date, first), last)
    }

    var now: Date { clock.now }
}
