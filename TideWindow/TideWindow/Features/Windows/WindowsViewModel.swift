//
//  WindowsViewModel.swift
//  TideWindow
//
//  E02-F02 — the North Star surface. Merges derivation (E02-F01) with MET
//  Norway samples, applies R-2.2.x scoring and R-2.3.1 ranking, and models
//  R-2.4.1's fan-out deadline and R-2.5.1's manual-refresh limiter.
//
//  Zero SwiftUI imports (Phase 4 STEP 3 gate). Everything here is testable with
//  mocks and an injected clock — including the deadline, which is why the
//  budget is a parameter and not a literal at the call site.
//

import Foundation
import Observation

@Observable
@MainActor
final class WindowsViewModel {

    // MARK: - State

    private(set) var state: ViewState<[RankedWindow]> = .idle

    /// AC6: set when MET Norway refuses us. Distinct from `state == .error`,
    /// because tide-only scores ARE still shown — the banner sits above a list
    /// that works, rather than replacing it. A screen that goes blank because
    /// the wind is unavailable throws away the half of the answer we have.
    private(set) var forecastBanner: AppError?

    /// ERR-TID-001: set when a spot's tides could not be fetched and the list
    /// has something else to show. With nothing to show it is `state == .error`.
    private(set) var tideBanner: AppError?

    /// AC4: `.refreshable` already serialises gestures, but a foreground
    /// refresh and a pull can still overlap. Set synchronously.
    private(set) var isRefreshing = false

    /// AC1's CTA target — the spot that came closest to clearing its rule, so
    /// "Loosen a rule" opens the rule most worth loosening rather than the
    /// first spot alphabetically.
    private(set) var nearestMissSpotId: UUID?

    /// ERR-DAT-001: a refresh no longer makes the window the user armed. They
    /// counted on its reminder, so its going has to be said, on the screen they
    /// come back to and until they have seen it.
    private(set) var armedWindowWasVoided = false

    func dismissVoidedNotice() {
        armedWindowWasVoided = false
    }

    /// Called once a refresh has written its scores, for the screens that show
    /// one of these windows.
    var onScoresSaved: () -> Void = {}

    /// A rule, spot or armed window changed while a refresh was running.
    private var changedDuringRefresh = false

    // MARK: - Dependencies

    private let spotRepository: any SpotRepository
    private let ruleRepository: any RuleRepository
    private let windowRepository: any WindowRepository
    private let derivation: any WindowDerivationServicing
    private let forecast: any ForecastRepository
    private let scoring: any ScoringUseCase
    private let ranking: any RankingUseCase
    private let entitlement: any EntitlementService
    /// Only for the station's time zone, which R-2.3.1 needs to file each window
    /// under the right calendar day.
    private let stationIndex: any StationIndex
    private let clock: any AppClock

    /// R-2.4.1: "Global deadline 6.0 s… On deadline, cancel outstanding tasks
    /// and score every spot with whatever data landed."
    /// R-2.4.1's deadline, named once. As a bare `6.0` default it was a
    /// literal the rule's documentation could drift away from — and it is the
    /// number that decides whether a slow station strands the whole list.
    /// `nonisolated` because a constant needs no isolation — and because the
    /// fan-out's deadline is checked from inside a detached task group, not
    /// from the main actor.
    nonisolated static let fanOutBudget: TimeInterval = 6.0

    private let fanOutBudget: TimeInterval

    /// R-2.5.1 exception: a manual pull may bypass the cache at most once per
    /// 10 minutes per spot.
    static let manualBypassInterval: TimeInterval = 600
    private var lastManualBypass: [UUID: Date] = [:]

    init(
        spotRepository: any SpotRepository,
        ruleRepository: any RuleRepository,
        windowRepository: any WindowRepository,
        derivation: any WindowDerivationServicing,
        forecast: any ForecastRepository,
        scoring: any ScoringUseCase = ScoringUseCaseImpl(),
        ranking: any RankingUseCase = WindowRankingUseCase(),
        entitlement: any EntitlementService,
        stationIndex: any StationIndex,
        clock: any AppClock = SystemClock(),
        fanOutBudget: TimeInterval = WindowsViewModel.fanOutBudget
    ) {
        self.spotRepository = spotRepository
        self.ruleRepository = ruleRepository
        self.windowRepository = windowRepository
        self.derivation = derivation
        self.forecast = forecast
        self.scoring = scoring
        self.ranking = ranking
        self.entitlement = entitlement
        self.stationIndex = stationIndex
        self.clock = clock
        self.fanOutBudget = fanOutBudget
    }

    // MARK: - Loading

    func load() async {
        guard state == .idle else { return }
        state = .loading
        await refresh(manual: false)
    }

    /// - Parameter manual: a pull-to-refresh, which may bypass the forecast
    ///   cache subject to the R-2.5.1 limiter. A foreground or scheduled
    ///   refresh never bypasses.
    func refresh(manual: Bool) async {
        // AC4: a second gesture inside the first is dropped, not queued. Queuing
        // would run the fan-out twice and decrement the R-2.5.1 limiter twice
        // for one user intent.
        //
        // A change is not a gesture. The refresh under way may already have read
        // the old rule, so one more runs after it.
        guard isRefreshing == false else {
            if manual == false { changedDuringRefresh = true }
            return
        }
        isRefreshing = true
        defer { isRefreshing = false }

        // Its own task, so the refresh outlives the view that asked for it.
        // SwiftUI cancels `.task` and `.refreshable` when the user changes tab,
        // and a fan-out cancelled from outside produces nothing, which rendered
        // as "No spots yet" and stayed there because `load()` runs only once.
        // R-2.4.1's deadline still bounds the work.
        await Task {
            await performRefresh(manual: manual)
            while changedDuringRefresh {
                changedDuringRefresh = false
                await performRefresh(manual: false)
            }
        }.value
    }

    private func performRefresh(manual: Bool) async {
        forecastBanner = nil
        tideBanner = nil
        await WindowCompletion.completeEnded(in: windowRepository, now: clock.now)
        // Armed again: the user has seen it and moved on.
        if let armed = try? await windowRepository.armedWindow(), armed.endAt > clock.now {
            armedWindowWasVoided = false
        }

        let spots: [Spot]
        let rules: [UUID: WindowRule]
        do {
            spots = try await spotRepository.fetchAll().filter { $0.status == .active }
            rules = try await ruleRepository.allRules()
        } catch let error as AppError {
            state = .error(error)
            return
        } catch {
            state = .error(.validationFailed(field: "windows", reason: "\(error)"))
            return
        }

        // An archived spot is not refreshed, so nothing below would ever take its
        // window back: it would go on reminding, and stand in the way of arming
        // another. The user removed the spot, so this is a disarm and not news.
        if let armed = try? await windowRepository.armedWindow(),
           spots.contains(where: { $0.id == armed.spotId }) == false {
            try? await windowRepository.setStatus(.scored, forWindow: armed.id)
        }

        guard spots.isEmpty == false else {
            // No spots is not "nothing in range" — it is a different screen with
            // different copy, and E01-F01 owns it. Empty here, and the View
            // picks the right message from the spot count.
            state = .empty
            nearestMissSpotId = nil
            onScoresSaved()
            return
        }

        if manual {
            recordManualBypass(for: spots)
        }

        let horizonDays = await horizonDays()
        let horizon = Double(horizonDays) * 86_400

        // §20.1: the first list comes from what was saved, not from the network.
        // Only the first: later the list on screen is already this good.
        if state == .loading {
            var saved: [RankedWindow] = []
            for spot in spots {
                saved += await savedWindows(for: spot) { $0.aged(now: $1) }
            }
            let ranked = ranking.rank(saved, now: clock.now, horizon: horizon)
            if ranked.isEmpty == false { state = .loaded(ranked) }
        }

        let scored = await fanOut(spots: spots, rules: rules, horizonDays: horizonDays)
        onScoresSaved()

        let ranked = ranking.rank(scored, now: clock.now, horizon: horizon)

        nearestMissSpotId = Self.nearestMiss(among: scored)
        guard ranked.isEmpty else {
            state = .loaded(ranked)
            return
        }

        // Three reasons for an empty list, and only the last one is about the
        // rule: no spots (above), no answer from NOAA, nothing in range.
        if let tideBanner {
            state = .error(tideBanner)
        } else {
            nearestMissSpotId = nearestMissSpotId ?? spots.first?.id
            state = .empty
        }
    }

    // MARK: - R-2.4.1 fan-out

    /// One task per spot under a global deadline. On expiry the outstanding
    /// tasks are cancelled and whatever landed is scored — a cancelled task that
    /// already has its tides still reports them, and R-2.2.3 covers the
    /// spots whose forecast never arrived, so a slow network degrades the
    /// CONFIDENCE of the answer rather than withholding it.
    private func fanOut(
        spots: [Spot], rules: [UUID: WindowRule], horizonDays: Int
    ) async -> [RankedWindow] {
        await withTaskGroup(of: FanOutEvent.self) { group in
            for spot in spots {
                let rule = rules[spot.id] ?? RulePresets.fallback
                group.addTask { [weak self] in
                    guard let self else { return .spotFinished(nil) }
                    return .spotFinished(
                        await self.score(spot: spot, rule: rule, horizonDays: horizonDays)
                    )
                }
            }

            // The deadline is a RACING TASK, not a timestamp comparison in the
            // loop. Comparing `clock.now` against a precomputed deadline reads
            // fine and never fires under an injected FixedClock — the clock does
            // not advance, so the branch is dead in exactly the tests that are
            // supposed to prove the deadline works, and the fan-out would hang
            // on a stalled network with the bound silently absent.
            //
            // `withTaskGroup` cancels every outstanding child when the body
            // returns, which is what makes R-2.4.1's "cancel outstanding tasks"
            // true rather than a comment.
            group.addTask { [fanOutBudget] in
                try? await Task.sleep(nanoseconds: UInt64(fanOutBudget * 1_000_000_000))
                return .deadlineReached
            }

            var results: [RankedWindow] = []
            var completed = 0
            for await event in group {
                switch event {
                case .deadlineReached:
                    // Keep collecting: cancelled tasks finish at once, and the
                    // group waits for them before returning either way.
                    group.cancelAll()
                case .spotFinished(let result):
                    completed += 1
                    if let result {
                        results.append(contentsOf: result.windows)
                        forecastBanner = forecastBanner ?? result.forecastRejection
                        tideBanner = tideBanner ?? result.tideFailure
                    }
                }
                if completed == spots.count {
                    group.cancelAll()
                    return results
                }
            }
            return results
        }
    }

    private enum FanOutEvent: Sendable {
        /// nil when the view model is gone. It still counts as finished, or the
        /// group would wait for a spot that is never coming.
        case spotFinished(SpotResult?)
        case deadlineReached
    }

    private struct SpotResult: Sendable {
        let windows: [RankedWindow]
        /// AC6: carried out rather than thrown, because a 403 must not take the
        /// spot's tide-only windows down with it.
        var forecastRejection: AppError?
        /// ERR-TID-001: `windows` are the saved ones, if there were any.
        var tideFailure: AppError?
    }

    private func score(
        spot: Spot, rule: WindowRule, horizonDays: Int
    ) async -> SpotResult? {
        let derived: [TideWindow]
        do {
            derived = try await derivation.deriveWindows(
                for: spot, rule: rule, horizonDays: horizonDays
            )
        } catch {
            // R-2.4.1 exception: a cancelled or failed task writes nothing
            // partial. One spot's tide outage must not empty the whole list.
            return SpotResult(
                windows: await savedWindows(for: spot) { $0.markedStale(now: $1) },
                tideFailure: Self.tideFailure(from: error)
            )
        }

        guard derived.isEmpty == false else {
            // The rule makes nothing here. That is an answer as well, and what
            // was saved under the old rule has to go with it.
            let kept = await save([], for: spot)
            let zone = await timeZoneIdentifier(for: spot)
            return SpotResult(windows: kept.map {
                RankedWindow(window: $0, spotName: spot.name, timeZoneIdentifier: zone)
            })
        }

        var samples: [ForecastSample] = []
        var rejection: AppError?
        var wasInterrupted = false
        do {
            let span = DateInterval(
                start: derived.map(\.forecastSpan.start).min() ?? clock.now,
                end: derived.map(\.forecastSpan.end).max() ?? clock.now
            )
            samples = try await forecast.samples(
                latitude: spot.forecastLatitude,
                longitude: spot.forecastLongitude,
                covering: span
            )
        } catch is CancellationError {
            // The deadline. The tides landed and the wind did not.
            rejection = .requestTimedOut(service: "forecast")
            wasInterrupted = true
        } catch let error as AppError {
            // AC2 / AC6: no wind is not no answer. Every window still scores
            // under R-2.2.3 at `.tideOnly`, capped at `.marginal`.
            rejection = error
        } catch {
            rejection = .forecastUnavailable
        }

        let coordinate = Coordinate(latitude: spot.latitude, longitude: spot.longitude)
        let now = clock.now

        let zone = await timeZoneIdentifier(for: spot)

        let scoredWindows: [TideWindow] = derived.map { window in
            let result = scoring.score(
                window: window, rule: rule, samples: samples,
                coordinate: coordinate, now: now
            )
            var scored = window
            scored.score = result.score
            scored.verdict = result.verdict
            scored.confidence = result.confidence
            scored.tideFactor = result.tideFactor
            scored.windFactor = result.windFactor
            scored.conditionFactor = result.conditionFactor
            scored.status = .scored
            scored.scoredAt = now
            scored.rationale = Self.rationale(
                for: result, rule: rule, samples: window.forecast(from: samples).samples
            )
            return scored
        }

        // R-2.4.1: a cancelled task never writes partial data. The forecast was
        // slow, not absent, so scores saved with wind in them are still the
        // better record. They keep their ids here so a tapped row still opens.
        if wasInterrupted,
           let saved = try? await windowRepository.windows(forSpot: spot.id),
           saved.contains(where: { $0.confidence != .tideOnly }) {
            return SpotResult(
                windows: scoredWindows.map {
                    RankedWindow(
                        window: $0.identified(from: saved),
                        spotName: spot.name, timeZoneIdentifier: zone
                    )
                },
                forecastRejection: rejection
            )
        }

        // PERSIST, and use what comes back. The repository matches on derived
        // identity (spot + start + end) rather than on the UUID that R-2.1.1
        // mints fresh on every derivation, so a window keeps the id a deep link
        // or a Live Activity is holding — and an ARMED window comes back armed
        // instead of being reset to `.scored` by this very refresh.
        let persisted = await save(scoredWindows, for: spot)

        let windows = persisted.map {
            RankedWindow(window: $0, spotName: spot.name, timeZoneIdentifier: zone)
        }

        return SpotResult(windows: windows, forecastRejection: rejection)
    }

    /// R-2.3.1 day grouping. A station lookup failure costs the day header its
    /// correct zone, never the window — GMT is the honest fallback, because
    /// guessing the device's zone would file a Maine window under a California
    /// date with nothing to signal it.
    private func timeZoneIdentifier(for spot: Spot) async -> String {
        guard let stationId = spot.stationId,
              let station = try? await stationIndex.station(id: stationId)
        else { return "GMT" }
        return station.timeZoneIdentifier
    }

    // MARK: - Saved windows

    private func save(_ windows: [TideWindow], for spot: Spot) async -> [TideWindow] {
        var windows = windows
        // Again here: it may have ended while this refresh was under way.
        await WindowCompletion.completeEnded(in: windowRepository, now: clock.now)
        var armed = try? await windowRepository.armedWindow()
        if armed?.spotId != spot.id { armed = nil }

        // R-2.1.1 only makes windows that have not begun. The one the user is
        // standing in is missing for that reason, not because the tide changed.
        // Unless it is another station's: scored before the spot was edited.
        if let underWay = armed, underWay.startAt < clock.now, underWay.scoredAt >= spot.updatedAt {
            windows.append(underWay)
        }

        guard let saved = try? await windowRepository.upsert(windows, forSpot: spot.id) else {
            return windows
        }
        if let armed, (try? await windowRepository.window(id: armed.id))?.status == .voided {
            armedWindowWasVoided = true
        }
        return saved
    }

    /// Shown while a refresh runs, and when it fails (AC6: "previously cached
    /// windows for that spot remain visible marked `.stale`"). `marked` applies
    /// to the display only; the saved rows are not touched.
    private func savedWindows(
        for spot: Spot, marked: (TideWindow, Date) -> TideWindow
    ) async -> [RankedWindow] {
        guard let saved = try? await windowRepository.windows(forSpot: spot.id) else { return [] }
        let now = clock.now
        let zone = await timeZoneIdentifier(for: spot)
        return saved
            // Scored before the spot was last edited: these may be another
            // station's tides, and a wrong time is worse than none.
            .filter { $0.scoredAt >= spot.updatedAt }
            .map {
                RankedWindow(
                    window: marked($0, now),
                    spotName: spot.name, timeZoneIdentifier: zone
                )
            }
    }

    private static func tideFailure(from error: any Error) -> AppError {
        // Anything else is the deadline, or a reply that could not be read.
        error as? AppError ?? .requestTimedOut(service: "NOAA CO-OPS")
    }

    // MARK: - Rationale

    /// §5.6: "no score is ever shown without that breakdown one tap away". This
    /// is the one-line version that rides on the row itself.
    ///
    /// AC2 requires the tide-only case to begin exactly "Tide only — no wind
    /// data", because that string is what tells the user the score is missing
    /// 50% of its inputs rather than being a genuinely mediocre window.
    ///
    /// - Parameter samples: only those that describe this window.
    static func rationale(
        for result: ScoredResult, rule: WindowRule, samples: [ForecastSample]
    ) -> String {
        guard result.confidence != .tideOnly else {
            return String(localized: "windows.rationale.tide_only")
        }

        // Speed and bearing from the same sample: the strongest gust, which is
        // also the one the score is based on.
        func gust(_ sample: ForecastSample) -> Double { sample.windGustMps ?? sample.windSpeedMps }
        let strongest = samples.max { gust($0) < gust($1) }
        let peak = Int(((strongest.map(gust) ?? 0) * ScoringUseCaseImpl.metresPerSecondToKnots).rounded())
        let bearing = strongest?.windFromDegrees ?? 0

        // Without a gust this is sustained wind, and calling it a gust would
        // understate it. That is the fallback source (G32).
        let format = strongest?.windGustMps == nil
            ? String(localized: "windows.rationale.no_gust_format")
            : String(localized: "windows.rationale.format")
        return String(
            format: format,
            rule.stagePhase.localizedDescription, peak, Self.compass(bearing)
        )
    }

    /// AC12 RTL: the bearing is described in the localized compass vocabulary
    /// rather than by an arrow glyph, which would need mirroring and would then
    /// point the wrong way — a mirrored compass arrow is a wrong answer, not a
    /// layout artefact.
    static func compass(_ degrees: Double) -> String {
        let points = [
            "compass.n", "compass.ne", "compass.e", "compass.se",
            "compass.s", "compass.sw", "compass.w", "compass.nw",
        ]
        let normalised = degrees.truncatingRemainder(dividingBy: 360)
        let positive = normalised < 0 ? normalised + 360 : normalised
        let index = Int((positive / 45).rounded()) % points.count
        return String(localized: String.LocalizationValue(points[index]))
    }

    // MARK: - Horizon and limiter

    /// R-4.1.2: free tier 7 days. Pro is user-selected; until F-009 stores that
    /// selection, Pro gets the free horizon rather than a guessed one — showing
    /// a Pro user 10 years of windows they never asked for would be worse than
    /// showing them 7 days.
    private func horizonDays() async -> Int {
        _ = await entitlement.current()
        return EntitlementLimits.freeHorizonDays
    }

    /// R-2.5.1 exception, per spot. Returns whether the bypass was granted, so a
    /// caller can tell the user their pull served cache.
    @discardableResult
    func recordManualBypass(for spots: [Spot]) -> [UUID: Bool] {
        let now = clock.now
        var granted: [UUID: Bool] = [:]
        for spot in spots {
            if let last = lastManualBypass[spot.id],
               now.timeIntervalSince(last) < Self.manualBypassInterval {
                granted[spot.id] = false
            } else {
                lastManualBypass[spot.id] = now
                granted[spot.id] = true
            }
        }
        return granted
    }

    // MARK: - AC1

    /// The spot holding the highest-scoring window that did NOT clear its rule.
    /// Nil when there is nothing to loosen — every window cleared, or there were
    /// no windows at all — and the CTA is hidden rather than pointing nowhere.
    static func nearestMiss(among windows: [RankedWindow]) -> UUID? {
        windows
            .filter { $0.window.verdict != .go }
            .max { $0.window.score < $1.window.score }?
            .window.spotId
    }
}

private extension TideWindow {
    /// R-2.5.2 by age alone, for a saved window whose refresh is still running.
    func aged(now: Date) -> TideWindow {
        now.timeIntervalSince(scoredAt) > ScoringUseCaseImpl.staleAfter ? markedStale(now: now) : self
    }

    /// R-2.5.2 applied to a saved window: stale at once, because the refresh
    /// that would have renewed it failed, and no longer a Go after 12 hours.
    func markedStale(now: Date) -> TideWindow {
        guard confidence != .tideOnly, confidence != .veryStale else { return self }
        var marked = self
        if now.timeIntervalSince(scoredAt) > ScoringUseCaseImpl.veryStaleAfter {
            marked.confidence = .veryStale
            if verdict == .go { marked.verdict = .marginal }
        } else {
            marked.confidence = .stale
        }
        return marked
    }

    /// This window under the id and status of the saved row for the same span.
    /// Derivation mints a new id every time, so an unsaved window has none that
    /// Spot Detail could look up. Unchanged when no saved row matches.
    func identified(from saved: [TideWindow]) -> TideWindow {
        guard let match = saved.first(where: {
            abs($0.startAt.timeIntervalSince(startAt)) < 1 && abs($0.endAt.timeIntervalSince(endAt)) < 1
        }) else { return self }
        return TideWindow(
            id: match.id, spotId: spotId, startAt: startAt, endAt: endAt,
            midHeightMeters: midHeightMeters, score: score, verdict: verdict,
            confidence: confidence, status: match.status,
            tideFactor: tideFactor, windFactor: windFactor,
            conditionFactor: conditionFactor, rationale: rationale, scoredAt: scoredAt
        )
    }
}
