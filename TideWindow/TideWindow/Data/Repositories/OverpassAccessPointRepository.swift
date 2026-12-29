//
//  OverpassAccessPointRepository.swift
//  TideWindow
//
//  Overpass / OpenStreetMap. E01-F02 · ERR-OSM-001 · R-4.2.1 · AC4.
//
//  An actor because the 60-second backoff (AC3) is shared mutable state read
//  from Spot Detail, which can be open for several spots in a session.
//

import Foundation

actor OverpassAccessPointRepository: AccessPointRepository {

    /// AC3: "backoff 60 s". Overpass sheds load by QUEUING rather than
    /// refusing, so retrying a rate-limited query immediately is the behaviour
    /// that turns one slow response into a queue for everyone.
    static let rateLimitBackoff: TimeInterval = 60

    /// AC4: "more than 50 elements returned → the 20 nearest are persisted".
    static let maximumPersisted = 20

    private let session: URLSession
    private let clock: any AppClock
    private var backoffUntil: Date?

    init(session: URLSession = .shared, clock: any AppClock = SystemClock()) {
        self.session = session
        self.clock = clock
    }

    func points(near spot: Spot, radiusMeters: Double) async throws -> [AccessPoint] {
        if let backoffUntil, clock.now < backoffUntil {
            // Still inside the backoff. Failing fast is the POINT — an
            // immediate retry is what the policy asks us not to do.
            throw AppError.accessPointsUnavailable
        }

        guard let request = OverpassRequest.interpreter(
            latitude: spot.latitude, longitude: spot.longitude
        ) else {
            throw AppError.accessPointsUnavailable
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.cancellableData(for: request)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw AppError.accessPointsUnavailable
        }

        if let http = response as? HTTPURLResponse, http.statusCode >= 400 {
            // 429 and 504 are Overpass's load-shedding responses.
            if http.statusCode == 429 || http.statusCode == 504 {
                backoffUntil = clock.now.addingTimeInterval(Self.rateLimitBackoff)
            }
            AppLogger.network.error("ERR-OSM-001 Overpass: \(http.statusCode, privacy: .public)")
            throw AppError.accessPointsUnavailable
        }

        do {
            return try Self.parse(data, spot: spot, now: clock.now)
        } catch {
            // AC3's OTHER rate-limit path: Overpass reports a runtime error
            // inside a 200 body. It is the same rate limit as a 429, so it must
            // arm the same backoff — the first version threw without arming it,
            // which would have let the app retry a load-shed instance
            // immediately and forever, on the one service that sheds by
            // QUEUEING rather than refusing.
            backoffUntil = clock.now.addingTimeInterval(Self.rateLimitBackoff)
            throw error
        }
    }

    /// Exposed for the test that proves the backoff actually suppresses the
    /// next call; there is no other way to observe an interval from outside.
    var isBackingOff: Bool {
        guard let backoffUntil else { return false }
        return clock.now < backoffUntil
    }

    // MARK: - Parsing

    static func parse(_ data: Data, spot: Spot, now: Date) throws -> [AccessPoint] {
        // Overpass answers a rate-limited or over-budget query with HTTP 200
        // and `"remark": "runtime error: ..."`. Checking the status code alone
        // reads that as an empty result — which surfaces to the user as "no
        // mapped access points" (AC1's EMPTY state) for what is really AC3's
        // ERROR state. Two different screens, and the wrong one is a lie about
        // the map.
        if let envelope = try? JSONDecoder().decode(OverpassEnvelope.self, from: data),
           let remark = envelope.remark,
           remark.localizedCaseInsensitiveContains("error") {
            AppLogger.network.error("ERR-OSM-001 Overpass remark: \(remark, privacy: .public)")
            throw AppError.accessPointsUnavailable
        }

        guard let envelope = try? JSONDecoder().decode(OverpassEnvelope.self, from: data) else {
            throw AppError.accessPointsUnavailable
        }

        let origin = Coordinate(latitude: spot.latitude, longitude: spot.longitude)

        let points: [AccessPoint] = envelope.elements.compactMap { element -> AccessPoint? in
            // A way or relation carries its position in `center`; a node
            // carries it directly.
            guard let latitude = element.lat ?? element.center?.lat,
                  let longitude = element.lon ?? element.center?.lon,
                  let kind = Self.kind(from: element.tags)
            else { return nil }

            return AccessPoint(
                id: "\(element.type)/\(element.id)",
                kind: kind,
                // Many OSM elements are genuinely unnamed. Left nil rather than
                // captioned "Parking" — inventing a name would make an unnamed
                // car park indistinguishable from one someone actually surveyed.
                name: element.tags?["name"],
                latitude: latitude,
                longitude: longitude,
                distanceMeters: GreatCircle.distanceMeters(
                    from: origin, to: Coordinate(latitude: latitude, longitude: longitude)
                ),
                // R-4.2.1. The attribution travels WITH the datum rather than
                // being a string a View is trusted to remember — which is why
                // the entity carries it at all, and why AC5 can require it in
                // the empty and error states without a second mechanism.
                attribution: OverpassRequest.attribution,
                fetchedAt: now
            )
        }

        // AC4: nearest first, capped at 20. Sorting BEFORE the cap is the whole
        // requirement — capping an unsorted list keeps whichever twenty Overpass
        // happened to emit first, which for a 1.5 km radius is arbitrary.
        return Array(points.sorted { $0.distanceMeters < $1.distanceMeters }
            .prefix(maximumPersisted))
    }

    static func kind(from tags: [String: String]?) -> AccessKind? {
        guard let tags else { return nil }
        if tags["amenity"] == "parking" { return .parking }
        if tags["leisure"] == "slipway" { return .slipway }
        if tags["man_made"] == "pier" { return .pier }
        if tags["highway"] == "footway" { return .footpath }
        return nil
    }
}

// MARK: - DTOs

private struct OverpassEnvelope: Decodable {
    struct Element: Decodable {
        struct Center: Decodable {
            let lat: Double
            let lon: Double
        }
        let type: String
        let id: Int
        let lat: Double?
        let lon: Double?
        let center: Center?
        let tags: [String: String]?
    }
    let elements: [Element]
    /// Present, with HTTP 200, when the query hit a server-side limit.
    let remark: String?
}
