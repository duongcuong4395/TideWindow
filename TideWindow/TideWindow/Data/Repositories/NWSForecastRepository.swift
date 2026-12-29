//
//  NWSForecastRepository.swift
//  TideWindow
//
//  Wind, gusts and cloud from the US National Weather Service: seven days, for
//  every US coast. Outside the US it answers with an error, and
//  `FallbackForecastRepository` takes over.
//

import Foundation

actor NWSForecastRepository: ForecastRepository {

    private struct CacheEntry {
        let samples: [ForecastSample]
        let expiresAt: Date
    }

    /// The service's own `max-age` for a forecast.
    static let cacheLifetime: TimeInterval = 3600

    private let session: URLSession
    private var cache: [String: CacheEntry] = [:]
    private var grids: [String: NWSRequest.Grid] = [:]

    init(session: URLSession = .shared) {
        self.session = session
    }

    // MARK: - ForecastRepository

    func samples(
        latitude: Double, longitude: Double, covering: DateInterval
    ) async throws -> [ForecastSample] {
        let key = MetNoForecastRepository.cacheKey(latitude: latitude, longitude: longitude)
        if let cached = cache[key], cached.expiresAt > Date() {
            return cached.samples.filter { covering.contains($0.validAt) }
        }

        let grid: NWSRequest.Grid
        if let known = grids[key] {
            grid = known
        } else {
            let data = try await fetch(NWSRequest.point(latitude: latitude, longitude: longitude))
            grid = try Self.decode(PointEnvelope.self, from: data).properties
            grids[key] = grid
        }

        let samples: [ForecastSample]
        let fetchedAt = Date()
        let expiresAt = fetchedAt.addingTimeInterval(Self.cacheLifetime)
        do {
            let data = try await fetch(NWSRequest.forecast(grid))
            samples = try Self.parse(data, expiresAt: expiresAt, fetchedAt: fetchedAt)
        } catch {
            // The grid is occasionally redrawn; look the point up again next time.
            grids[key] = nil
            throw error
        }

        cache[key] = CacheEntry(samples: samples, expiresAt: expiresAt)
        return samples.filter { covering.contains($0.validAt) }
    }

    /// Clears everything, for the reason `MetNoForecastRepository` gives.
    func invalidate(spotId: UUID) async {
        cache.removeAll()
    }

    // MARK: - Fetch

    private func fetch(_ request: URLRequest?) async throws -> Data {
        guard let request else { throw AppError.forecastUnavailable }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.cancellableData(for: request)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw AppError.requestTimedOut(service: "National Weather Service")
        }

        if let status = (response as? HTTPURLResponse)?.statusCode, status >= 400 {
            AppLogger.network.notice("National Weather Service: \(status, privacy: .public)")
            throw AppError.forecastUnavailable
        }
        return data
    }

    // MARK: - Parsing

    /// Each quantity comes as its own list of intervals ("22 km/h from 21:00
    /// for 3 hours"), and their boundaries do not line up. They are cut into
    /// hours here, which is the finest step the service uses.
    static func parse(_ data: Data, expiresAt: Date, fetchedAt: Date) throws -> [ForecastSample] {
        let layers = try decode(GridEnvelope.self, from: data).properties
        let speeds = try layers.windSpeed.hourly(unit: metresPerSecond)
        let gusts = try layers.windGust.hourly(unit: metresPerSecond)
        let directions = try layers.windDirection.hourly()
        let clouds = try layers.skyCover.hourly()

        return speeds.keys.sorted().compactMap { hour in
            // Dropped rather than defaulted, as in `MetNoForecastRepository`. A
            // missing gust is kept as nil: scoring knows what to do with that.
            guard let speed = speeds[hour], let bearing = directions[hour], let cloud = clouds[hour]
            else { return nil }
            return ForecastSample(
                id: UUID(), validAt: hour,
                windSpeedMps: speed, windGustMps: gusts[hour],
                windFromDegrees: bearing, cloudAreaFractionPercent: cloud,
                airTemperatureCelsius: nil,
                expiresAt: expiresAt, fetchedAt: fetchedAt,
                validUntil: hour.addingTimeInterval(3600)
            )
        }
    }

    /// Factors to m/s. A unit that is not listed is an error, never a guess:
    /// reading knots as km/h would turn a gale into a Go.
    private static let metresPerSecond: [String: Double] = [
        "wmoUnit:km_h-1": 1 / 3.6,
        "wmoUnit:m_s-1": 1,
    ]

    private static func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        do {
            return try JSONDecoder().decode(type, from: data)
        } catch {
            throw AppError.forecastUnavailable
        }
    }

    /// "2026-12-28T21:00:00+00:00/PT3H". Durations run from `PT1H` to `P7DT12H`.
    static func interval(_ text: String) -> DateInterval? {
        let parts = text.split(separator: "/")
        guard parts.count == 2, let start = timestamp.date(from: String(parts[0])),
              let seconds = duration(parts[1]), seconds > 0
        else { return nil }
        return DateInterval(start: start, duration: seconds)
    }

    /// Read by hand: a forecast has some 250 of these, and a regular expression
    /// took a quarter of a millisecond for each.
    private static func duration(_ text: Substring) -> TimeInterval? {
        guard text.first == "P" else { return nil }
        var seconds = 0.0
        var number = ""
        var isTime = false
        for character in text.dropFirst() {
            switch character {
            case "0"..."9":
                number.append(character)
                continue
            case "T" where isTime == false && number.isEmpty:
                isTime = true
                continue
            default:
                break
            }
            guard let value = Double(number) else { return nil }
            switch character {
            case "D" where isTime == false: seconds += value * 86_400
            case "H" where isTime: seconds += value * 3600
            case "M" where isTime: seconds += value * 60
            default: return nil
            }
            number = ""
        }
        return number.isEmpty ? seconds : nil
    }

    private static let timestamp: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ssXXXXX"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "GMT")
        return formatter
    }()

    // MARK: - DTOs

    private struct PointEnvelope: Decodable { let properties: NWSRequest.Grid }

    private struct GridEnvelope: Decodable {
        struct Layers: Decodable {
            let windSpeed: Layer
            let windGust: Layer
            let windDirection: Layer
            let skyCover: Layer
        }
        let properties: Layers
    }

    private struct Layer: Decodable {
        struct Entry: Decodable {
            let validTime: String
            let value: Double?
        }
        let uom: String?
        let values: [Entry]

        /// The value in force at the start of each hour, by hour.
        func hourly(unit factors: [String: Double]? = nil) throws -> [Date: Double] {
            var factor = 1.0
            if let factors {
                // An empty layer carries no unit, and has nothing to convert.
                guard values.isEmpty == false else { return [:] }
                guard let known = uom.flatMap({ factors[$0] }) else {
                    AppLogger.network.error("National Weather Service: unknown unit \(uom ?? "none", privacy: .public)")
                    throw AppError.forecastUnavailable
                }
                factor = known
            }

            var result: [Date: Double] = [:]
            for entry in values {
                guard let value = entry.value,
                      let interval = NWSForecastRepository.interval(entry.validTime)
                else { continue }
                var hour = interval.start
                while hour < interval.end {
                    result[hour] = value * factor
                    hour += 3600
                }
            }
            return result
        }
    }
}
