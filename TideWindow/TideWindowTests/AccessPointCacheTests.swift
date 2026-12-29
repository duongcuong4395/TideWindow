//
//  AccessPointCacheTests.swift
//  TideWindowTests
//
//  R-4.2.2: Overpass is asked once per spot, then again after 90 days.
//

import Foundation
import Testing
@testable import TideWindow

@Suite("Saved access points — R-4.2.2")
struct AccessPointCacheTests {

    private static let epoch = Date(timeIntervalSince1970: 1_786_000_000)
    private let clock = MutableClock(epoch)
    private let overpass = MockAccessPointRepository(points: [point("node/1")])
    private let cache: AccessPointCache

    init() throws {
        cache = AccessPointCache(modelContainer: try TidePredictionCache.makeContainer(inMemory: true))
    }

    private static func point(_ id: String) -> AccessPoint {
        AccessPoint(
            id: id, kind: .parking, name: nil, latitude: 38.31, longitude: -123.05,
            distanceMeters: 120, attribution: OverpassRequest.attribution, fetchedAt: epoch
        )
    }

    private let spot = Spot(
        id: UUID(), name: "Bodega", latitude: 38.31, longitude: -123.05,
        status: .active, createdAt: epoch, updatedAt: epoch, sortIndex: 0, stationId: "9415625"
    )

    /// A new value each time, like a new launch. Only the store is shared.
    private func points(near spot: Spot? = nil) async throws -> [AccessPoint] {
        try await CachingAccessPointRepository(upstream: overpass, cache: cache, clock: clock)
            .points(near: spot ?? self.spot, radiusMeters: 1500)
    }

    @Test("Opening the same spot again, even after a relaunch, asks nobody")
    func askedOnce() async throws {
        let first = try await points()
        #expect(first.map(\.id) == ["node/1"])
        #expect(try await points() == first)
        #expect(await overpass.callCount == 1)
    }

    @Test("Nothing mapped nearby is an answer too")
    func emptyIsRemembered() async throws {
        await overpass.setPoints([])
        #expect(try await points().isEmpty)
        #expect(try await points().isEmpty)
        #expect(await overpass.callCount == 1)
    }

    @Test("After 90 days it asks again, and keeps the old points if that fails")
    func refreshedAfterNinetyDays() async throws {
        _ = try await points()
        clock.advance(by: CachingAccessPointRepository.maximumAge)

        await overpass.setError(.accessPointsUnavailable)
        #expect(try await points().map(\.id) == ["node/1"])
        #expect(await overpass.callCount == 2)

        await overpass.setError(nil)
        await overpass.setPoints([Self.point("node/2")])
        #expect(try await points().map(\.id) == ["node/2"])
        _ = try await points()
        #expect(await overpass.callCount == 3)
    }

    @Test("A spot that moved is asked about again")
    func movedSpot() async throws {
        _ = try await points()
        var moved = spot
        moved.latitude = 38.40
        _ = try await points(near: moved)
        #expect(await overpass.callCount == 2)
    }

    @Test("A failure with nothing saved is reported, and not remembered")
    func failureIsNotSaved() async throws {
        await overpass.setError(.accessPointsUnavailable)
        await #expect(throws: AppError.accessPointsUnavailable) { try await points() }
        await overpass.setError(nil)
        #expect(try await points().count == 1)
    }

    @Test("Leaving and coming back joins the request already running")
    func leavingKeepsTheRequest() async throws {
        let slow = SlowOverpass(points: [Self.point("node/1")])
        let sut = CachingAccessPointRepository(upstream: slow, cache: cache, clock: clock)

        let visit = Task { try await sut.points(near: spot, radiusMeters: 1500) }
        await slow.waitUntilAsked()
        visit.cancel()
        let second = Task { try await sut.points(near: spot, radiusMeters: 1500) }
        try await Task.sleep(for: .milliseconds(50))
        await slow.answer()

        #expect(try await second.value.map(\.id) == ["node/1"])
        #expect(await slow.callCount == 1)
        #expect(try await cache.points(for: spot)?.points.count == 1)
    }
}

/// Answers when told to, and gives up when cancelled, as URLSession does.
private actor SlowOverpass: AccessPointRepository {
    private let result: [AccessPoint]
    private var isAnswering = false
    private(set) var callCount = 0

    init(points: [AccessPoint]) { result = points }

    func answer() { isAnswering = true }
    func waitUntilAsked() async {
        while callCount == 0 { try? await Task.sleep(for: .milliseconds(1)) }
    }

    func points(near spot: Spot, radiusMeters: Double) async throws -> [AccessPoint] {
        callCount += 1
        while isAnswering == false { try await Task.sleep(for: .milliseconds(1)) }
        return result
    }
}
