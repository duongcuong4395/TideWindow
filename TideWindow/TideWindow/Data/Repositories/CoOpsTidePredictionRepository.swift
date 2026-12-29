//
//  CoOpsTidePredictionRepository.swift
//  TideWindow
//
//  NOAA CO-OPS Data Retrieval API. No key, no registration — the obligations
//  are behavioural, not credential-based, which is why they live in
//  CoOpsRequest and CoOpsRequestSpacer rather than in a config file.
//

import Foundation

actor CoOpsTidePredictionRepository: TidePredictionRepository {

    private let session: URLSession
    private let spacer: CoOpsRequestSpacer
    private let stationIndex: any StationIndex

    init(
        session: URLSession = .shared,
        spacer: CoOpsRequestSpacer = CoOpsRequestSpacer(),
        stationIndex: any StationIndex
    ) {
        self.session = session
        self.spacer = spacer
        self.stationIndex = stationIndex
    }

    // MARK: - TidePredictionRepository

    func extremes(stationId: String, from: Date, to: Date) async throws -> [TideExtreme] {
        try await fetch(stationId: stationId, from: from, to: to, interval: .highLow)
    }

    /// R-1.2.1: continuous predictions are HARMONIC ONLY. A subordinate station
    /// returns an error body for `interval=6`, so asking is both futile and a
    /// wasted call against a service that asks us to space out load.
    func continuous(stationId: String, around: Date) async throws -> [TideExtreme] {
        let station = try await stationIndex.station(id: stationId)
        guard station.supportsContinuousPredictions else {
            throw AppError.predictionsUnavailable(stationId: stationId)
        }
        // §12h span either side, per R-4.1.2.
        return try await fetch(
            stationId: stationId,
            from: around.addingTimeInterval(-12 * 3600),
            to: around.addingTimeInterval(12 * 3600),
            interval: .sixMinute
        )
    }

    func refresh(stationId: String, horizonDays: Int) async throws {
        _ = try await extremes(
            stationId: stationId,
            from: Date(),
            to: Date().addingTimeInterval(Double(horizonDays) * 86_400)
        )
    }

    // MARK: - Fetch

    private func fetch(
        stationId: String, from: Date, to: Date, interval: CoOpsRequest.Interval
    ) async throws -> [TideExtreme] {
        let station = try await stationIndex.station(id: stationId)

        // R-1.2.2: the datum comes from the STATION. Great Lakes stations use
        // LWD, and a hardcoded "MLLW" would silently request a datum the station
        // does not publish.
        guard let request = CoOpsRequest.predictions(
            stationId: stationId, from: from, to: to,
            interval: interval, datum: station.datum
        ) else {
            throw AppError.predictionsUnavailable(stationId: stationId)
        }

        // §20.3 — space out load before every call, not just the first.
        await spacer.waitForSlot()

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.cancellableData(for: request)
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as URLError where Self.offlineCodes.contains(error.code) {
            throw AppError.networkUnavailable
        } catch {
            throw AppError.requestTimedOut(service: "NOAA CO-OPS")
        }

        if let http = response as? HTTPURLResponse, http.statusCode >= 400 {
            throw AppError.predictionsUnavailable(stationId: stationId)
        }

        return try Self.parse(data, stationId: stationId, datum: station.datum)
    }

    /// The device has no connection, as opposed to NOAA not answering.
    private static let offlineCodes: Set<URLError.Code> = [
        .notConnectedToInternet, .dataNotAllowed, .internationalRoamingOff,
    ]

    // MARK: - Parsing

    /// CO-OPS returns HTTP 200 with an `{"error":{"message":…}}` BODY for many
    /// failures — an unknown station, an unsupported interval, a span past the
    /// documented cap. Checking the status code alone would treat those as
    /// success and parse an empty prediction list, which surfaces to the user as
    /// "no windows" rather than as an error worth retrying (ERR-TID-001).
    static func parse(_ data: Data, stationId: String, datum: String) throws -> [TideExtreme] {
        let decoder = JSONDecoder()

        if let failure = try? decoder.decode(CoOpsErrorEnvelope.self, from: data),
           failure.error.message.isEmpty == false {
            AppLogger.network.error(
                "ERR-TID-001 CO-OPS: \(failure.error.message, privacy: .public)"
            )
            throw AppError.predictionsUnavailable(stationId: stationId)
        }

        let envelope = try decoder.decode(CoOpsPredictionEnvelope.self, from: data)
        let fetchedAt = Date()

        return envelope.predictions.compactMap { row in
            guard let timestamp = Self.timestampFormatter.date(from: row.t),
                  let height = Double(row.v)
            else { return nil }

            // `type` is "H" or "L". A row with neither is malformed; dropping it
            // is safer than guessing a phase, because phase decides the segment
            // direction in R-2.1.1.
            let kind: ExtremeKind
            switch row.type?.uppercased() {
            case "H": kind = .high
            case "L": kind = .low
            default: return nil
            }

            return TideExtreme(
                id: UUID(), timestamp: timestamp, heightMeters: height,
                kind: kind, datum: datum, fetchedAt: fetchedAt
            )
        }
    }

    /// CO-OPS returns "yyyy-MM-dd HH:mm" and we always request GMT.
    static let timestampFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        formatter.timeZone = TimeZone(identifier: "GMT")
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter
    }()
}

// MARK: - DTOs

private struct CoOpsErrorEnvelope: Decodable {
    struct Payload: Decodable { let message: String }
    let error: Payload
}

private struct CoOpsPredictionEnvelope: Decodable {
    struct Row: Decodable {
        let t: String
        let v: String
        /// Absent on `interval=6` responses, which are continuous rather than
        /// extremes.
        let type: String?
    }
    let predictions: [Row]
}
