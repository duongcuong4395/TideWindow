//
//  CachingAccessPointRepository.swift
//  TideWindow
//
//  Asks Overpass once per spot, then again after 90 days (R-4.2.2). Without it
//  every visit to Spot Detail sent the query again, to a volunteer-run server
//  that can take half a minute to answer.
//

import Foundation

actor CachingAccessPointRepository: AccessPointRepository {

    static let maximumAge: TimeInterval = 90 * 86_400

    private let upstream: any AccessPointRepository
    private let cache: AccessPointCache
    private let clock: any AppClock
    private var inFlight: [UUID: Task<[AccessPoint], any Error>] = [:]

    init(upstream: any AccessPointRepository, cache: AccessPointCache, clock: any AppClock) {
        self.upstream = upstream
        self.cache = cache
        self.clock = clock
    }

    func points(near spot: Spot, radiusMeters: Double) async throws -> [AccessPoint] {
        let saved = await savedPoints(for: spot)
        if let saved, clock.now.timeIntervalSince(saved.fetchedAt) < Self.maximumAge {
            return saved.points
        }
        do {
            return try await fetch(near: spot, radiusMeters: radiusMeters)
        } catch {
            // AC2: old points, shown with their date, say more than an error.
            guard let saved else { throw error }
            return saved.points
        }
    }

    /// Its own task, shared by everyone waiting for the same spot. The answer
    /// is saved even if the user has left the screen: the server has done the
    /// work by then, and coming back would only ask it to start over.
    private func fetch(near spot: Spot, radiusMeters: Double) async throws -> [AccessPoint] {
        if let running = inFlight[spot.id] { return try await running.value }

        let task = Task {
            let points = try await upstream.points(near: spot, radiusMeters: radiusMeters)
            do {
                try await cache.save(points, for: spot, fetchedAt: clock.now)
            } catch {
                AppLogger.data.error("Access points not saved: \(error.localizedDescription, privacy: .public)")
            }
            return points
        }
        inFlight[spot.id] = task
        defer { inFlight[spot.id] = nil }
        return try await task.value
    }

    /// An unreadable cache is an empty one: OpenStreetMap still has the answer.
    private func savedPoints(for spot: Spot) async -> SavedAccessPoints? {
        do {
            return try await cache.points(for: spot)
        } catch {
            AppLogger.data.error("Saved access points unreadable: \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }
}
