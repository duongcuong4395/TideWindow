//
//  CachingTidePredictionRepository.swift
//  TideWindow
//
//  Answers from the saved tide table, and asks NOAA only when that table is too
//  old or too short (R-2.4.1). Without it every launch called CO-OPS, which
//  publishes no quota but refuses clients that call too often (RK-11).
//

import Foundation

struct CachingTidePredictionRepository: TidePredictionRepository {

    /// R-2.4.1: "if the cache is older than 7 days or the horizon has advanced".
    static let maximumAge: TimeInterval = 7 * 86_400

    /// Fetched beyond what was asked for. The horizon moves forward every day,
    /// so a table that ended exactly at it would be too short the next morning.
    static let headroom: TimeInterval = maximumAge

    let upstream: any TidePredictionRepository
    let cache: TidePredictionCache
    let clock: any AppClock

    func extremes(stationId: String, from: Date, to: Date) async throws -> [TideExtreme] {
        let wanted = Self.wholeDays(from: from, to: to)
        let now = clock.now

        // A span in the past must not replace the table the next days need.
        guard wanted.end > now else {
            return try await upstream.extremes(stationId: stationId, from: from, to: to)
        }

        let saved = await savedPredictions(stationId: stationId)
        if let saved,
           now.timeIntervalSince(saved.fetchedAt) < Self.maximumAge,
           saved.coverage.start <= wanted.start, saved.coverage.end >= wanted.end {
            return Self.within(wanted, saved.extremes)
        }

        do {
            let fetched = try await fetchAndSave(
                stationId: stationId, from: from, to: to.addingTimeInterval(Self.headroom)
            )
            return Self.within(wanted, fetched)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            // §20.6: NOAA down → the saved table. Tides are computed years
            // ahead, so an old table is short, not wrong. It has to reach past
            // now, or an outage would read as "nothing in range".
            let usable = Self.within(wanted, saved?.extremes ?? [])
            guard usable.contains(where: { $0.timestamp > max(now, from) }) else { throw error }
            AppLogger.data.notice("NOAA unavailable; using the saved tide table")
            return usable
        }
    }

    func continuous(stationId: String, around: Date) async throws -> [TideExtreme] {
        try await upstream.continuous(stationId: stationId, around: around)
    }

    func refresh(stationId: String, horizonDays: Int) async throws {
        _ = try await fetchAndSave(
            stationId: stationId, from: clock.now,
            to: clock.now.addingTimeInterval(Double(horizonDays) * 86_400)
        )
    }

    // MARK: - Helpers

    private func fetchAndSave(stationId: String, from: Date, to: Date) async throws -> [TideExtreme] {
        let fetched = try await upstream.extremes(stationId: stationId, from: from, to: to)
        // An empty table would answer "no tides" for a week.
        guard fetched.isEmpty == false else { return fetched }
        do {
            try await cache.save(
                SavedTidePredictions(
                    coverage: Self.wholeDays(from: from, to: to),
                    fetchedAt: clock.now, extremes: fetched
                ),
                stationId: stationId
            )
        } catch {
            AppLogger.data.error("Tide table not saved: \(error.localizedDescription, privacy: .public)")
        }
        return fetched
    }

    /// An unreadable cache is an empty one: NOAA still has the answer.
    private func savedPredictions(stationId: String) async -> SavedTidePredictions? {
        do {
            return try await cache.predictions(stationId: stationId)
        } catch {
            AppLogger.data.error("Saved tide table unreadable: \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }

    /// CO-OPS takes dates without times and answers for whole GMT days. The
    /// cache answers the same way, so a caller gets the same extremes from both.
    private static func wholeDays(from: Date, to: Date) -> DateInterval {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return DateInterval(
            start: calendar.startOfDay(for: from),
            end: calendar.startOfDay(for: to).addingTimeInterval(86_400)
        )
    }

    private static func within(_ span: DateInterval, _ extremes: [TideExtreme]) -> [TideExtreme] {
        extremes.filter { $0.timestamp >= span.start && $0.timestamp < span.end }
    }
}
