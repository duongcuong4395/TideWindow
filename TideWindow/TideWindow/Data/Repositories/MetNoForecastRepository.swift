//
//  MetNoForecastRepository.swift
//  TideWindow
//
//  MET Norway Locationforecast 2.0. R-2.5.1 (cache/revalidation) · R-1.1.2
//  (4-decimal coordinates) · §20.3 (User-Agent).
//
//  An actor because the cache is shared mutable state read from the window
//  derivation fan-out (R-2.4.1), which runs one task per spot concurrently.
//

import Foundation

actor MetNoForecastRepository: ForecastRepository {

    /// What one coordinate's forecast costs us to keep, and what we need to
    /// revalidate it cheaply.
    private struct CacheEntry {
        var samples: [ForecastSample]
        var expiresAt: Date
        /// The prior response's `Last-Modified`, replayed as `If-Modified-Since`
        /// so an unchanged forecast comes back 304 with no body.
        var lastModified: String?
    }

    private let session: URLSession
    private var cache: [String: CacheEntry] = [:]

    init(session: URLSession = .shared) {
        self.session = session
    }

    // MARK: - ForecastRepository

    func samples(
        latitude: Double, longitude: Double, covering: DateInterval
    ) async throws -> [ForecastSample] {
        let key = Self.cacheKey(latitude: latitude, longitude: longitude)
        let now = Date()

        // R-2.5.1. Honouring `Expires` is a TOS obligation, not an
        // optimisation — this branch is the one MET Norway asks us to take.
        if let cached = cache[key], cached.expiresAt > now {
            return cached.samples.filter { covering.contains($0.validAt) }
        }

        guard let request = MetNoRequest.forecast(
            latitude: latitude, longitude: longitude,
            lastModified: cache[key]?.lastModified
        ) else {
            throw AppError.forecastUnavailable
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.cancellableData(for: request)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw AppError.requestTimedOut(service: "MET Norway")
        }

        let http = response as? HTTPURLResponse
        let fetchedAt = Date()

        // 304: the forecast has not changed. Re-arm the expiry from the new
        // headers and keep the samples we already have — re-parsing an empty
        // body would throw and re-fetching would defeat the revalidation.
        if http?.statusCode == 304, let cached = cache[key] {
            cache[key]?.expiresAt = MetNoRequest.expiry(from: http, fetchedAt: fetchedAt)
            return cached.samples.filter { covering.contains($0.validAt) }
        }

        // 403 is the compliance failure mode — a missing/generic User-Agent or a
        // 5-decimal coordinate. It is surfaced distinctly from a plain outage
        // because it is a TOS incident that will not fix itself on retry.
        if let status = http?.statusCode, status == 403 {
            AppLogger.network.error(
                "ERR-WX-001 MET Norway refused the request (403) — check User-Agent and coordinate precision"
            )
            throw AppError.forecastRejected(reason: "403")
        }

        if let status = http?.statusCode, status >= 400 {
            AppLogger.network.error("ERR-WX-001 MET Norway: \(status, privacy: .public)")
            throw AppError.forecastUnavailable
        }

        let expiresAt = MetNoRequest.expiry(from: http, fetchedAt: fetchedAt)
        let samples = try Self.parse(data, expiresAt: expiresAt, fetchedAt: fetchedAt)

        cache[key] = CacheEntry(
            samples: samples,
            expiresAt: expiresAt,
            lastModified: http?.value(forHTTPHeaderField: "Last-Modified")
        )

        return samples.filter { covering.contains($0.validAt) }
    }

    /// The protocol keys invalidation by spot, but fetching is keyed by
    /// coordinate — this repository never learns which spot a coordinate
    /// belongs to, and giving it that knowledge would put spot identity into a
    /// network layer that has no other use for it.
    ///
    /// So this clears everything. Over-invalidating costs at most a handful of
    /// refetches on an action a user takes rarely (deleting or moving a spot),
    /// which is cheaper than the coupling.
    func invalidate(spotId: UUID) async {
        cache.removeAll()
    }

    // MARK: - Cache key

    /// Keyed on the TRUNCATED coordinate, because that is what actually goes on
    /// the wire (R-1.1.2). Two spots 3 m apart resolve to one request, which is
    /// the behaviour the 4-decimal rule is asking for.
    static func cacheKey(latitude: Double, longitude: Double) -> String {
        String(
            format: "%.4f,%.4f",
            MetNoRequest.truncated(latitude), MetNoRequest.truncated(longitude)
        )
    }

    // MARK: - Parsing

    static func parse(_ data: Data, expiresAt: Date, fetchedAt: Date) throws -> [ForecastSample] {
        let envelope: MetNoEnvelope
        do {
            envelope = try JSONDecoder().decode(MetNoEnvelope.self, from: data)
        } catch {
            throw AppError.forecastUnavailable
        }

        return envelope.properties.timeseries.compactMap { entry in
            guard let validAt = MetNoRequest.iso8601.date(from: entry.time) else { return nil }
            let details = entry.data.instant.details

            // Wind direction and speed are the two the scoring formula cannot
            // substitute for. A row missing either is dropped rather than
            // defaulted — inventing 0 kt from due north would be a confident
            // wrong answer on the wind term.
            guard let speed = details.wind_speed,
                  let bearing = details.wind_from_direction
            else { return nil }

            return ForecastSample(
                id: UUID(),
                validAt: validAt,
                windSpeedMps: speed,
                // Absent beyond +60 h even on /complete. Left nil so
                // ScoringUseCaseImpl applies its documented fallback rather than
                // this layer guessing a multiplier.
                windGustMps: details.wind_speed_of_gust,
                windFromDegrees: bearing,
                cloudAreaFractionPercent: details.cloud_area_fraction ?? 0,
                airTemperatureCelsius: details.air_temperature,
                expiresAt: expiresAt,
                fetchedAt: fetchedAt
            )
        }
    }
}

// MARK: - DTOs

/// Field names match the MET Norway JSON exactly. Renaming them into Swift
/// style would need a CodingKeys block per level whose only content is the
/// rename, and the wire format is the thing worth being able to read here.
private struct MetNoEnvelope: Decodable {
    struct Properties: Decodable { let timeseries: [Entry] }
    struct Entry: Decodable {
        let time: String
        let data: EntryData
    }
    struct EntryData: Decodable { let instant: Instant }
    struct Instant: Decodable { let details: Details }
    struct Details: Decodable {
        let air_temperature: Double?
        let cloud_area_fraction: Double?
        let wind_from_direction: Double?
        let wind_speed: Double?
        /// `/complete` only, and absent past +60 h.
        let wind_speed_of_gust: Double?
    }
    let properties: Properties
}
