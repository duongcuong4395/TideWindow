//
//  TidePredictionCacheTests.swift
//  TideWindowTests
//
//  R-2.4.1: NOAA is asked only when the saved table is too old or too short.
//

import Foundation
import Testing
@testable import TideWindow

@Suite("Saved tide tables — R-2.4.1")
struct TidePredictionCacheTests {

    private static let epoch = Date(timeIntervalSince1970: 1_786_000_000)
    private static let day: TimeInterval = 86_400
    private let clock = MutableClock(epoch)
    private let noaa = MockTidePredictionRepository(extremes: tides(days: 40))
    private let cache: TidePredictionCache

    init() throws {
        cache = TidePredictionCache(modelContainer: try TidePredictionCache.makeContainer(inMemory: true))
    }

    /// A high or low every six hours, starting three days before the epoch.
    private static func tides(days: Int) -> [TideExtreme] {
        (0..<(days * 4)).map { index in
            TideExtreme(
                id: UUID(), timestamp: epoch.addingTimeInterval(Double(index) * 6 * 3600 - 3 * day),
                heightMeters: index.isMultiple(of: 2) ? 0.2 : 1.8,
                kind: index.isMultiple(of: 2) ? .low : .high,
                datum: "MLLW", fetchedAt: epoch
            )
        }
    }

    /// A new value each time, like a new launch. Only the store is shared.
    private var sut: CachingTidePredictionRepository {
        CachingTidePredictionRepository(upstream: noaa, cache: cache, clock: clock)
    }

    /// The span `WindowDerivationService` asks for.
    private func weekAhead(_ stationId: String = "9414290") async throws -> [TideExtreme] {
        try await sut.extremes(
            stationId: stationId,
            from: clock.now.addingTimeInterval(-2 * Self.day),
            to: clock.now.addingTimeInterval(9 * Self.day)
        )
    }

    @Test("A second launch gets the same tides without calling NOAA")
    func secondLaunchUsesTheSavedTable() async throws {
        let first = try await weekAhead()
        let second = try await weekAhead()
        #expect(first.isEmpty == false)
        #expect(second == first)
        #expect(await noaa.extremesCallCount == 1)
    }

    @Test("Six daily launches after the first cost nothing; the eighth day refreshes")
    func oneCallAWeek() async throws {
        for day in 0..<7 {
            clock.advance(by: Self.epoch.addingTimeInterval(Double(day) * Self.day).timeIntervalSince(clock.now))
            _ = try await weekAhead()
        }
        #expect(await noaa.extremesCallCount == 1)

        clock.advance(by: Self.epoch.addingTimeInterval(7 * Self.day).timeIntervalSince(clock.now))
        _ = try await weekAhead()
        #expect(await noaa.extremesCallCount == 2)
    }

    @Test("A short span is answered from the table, and only that span")
    func detailCurveUsesTheTable() async throws {
        _ = try await weekAhead()
        let curve = try await sut.extremes(
            stationId: "9414290",
            from: Self.epoch.addingTimeInterval(3 * Self.day),
            to: Self.epoch.addingTimeInterval(4 * Self.day)
        )
        // Whole GMT days, as NOAA answers: two days of four.
        #expect(curve.count == 8)
        #expect(await noaa.extremesCallCount == 1)
    }

    @Test("Each station has its own table")
    func stationsAreSeparate() async throws {
        _ = try await weekAhead("9414290")
        _ = try await weekAhead("9415625")
        #expect(await noaa.extremesCallCount == 2)
    }

    @Test("NOAA down after the table expired: the saved tides still answer")
    func outageUsesTheOldTable() async throws {
        _ = try await weekAhead()
        clock.advance(by: Self.epoch.addingTimeInterval(10 * Self.day).timeIntervalSince(clock.now))
        await noaa.setError(.predictionsUnavailable(stationId: "9414290"))

        let tides = try await weekAhead()
        #expect(tides.contains { $0.timestamp > clock.now.addingTimeInterval(4 * Self.day) })
    }

    @Test("NOAA down and the table has run out: an error, not an empty answer")
    func outageWithNothingAheadThrows() async throws {
        _ = try await weekAhead()
        clock.advance(by: Self.epoch.addingTimeInterval(18 * Self.day).timeIntervalSince(clock.now))
        await noaa.setError(.networkUnavailable)
        await #expect(throws: AppError.networkUnavailable) { try await weekAhead() }
    }

    @Test("NOAA down with nothing saved is an error")
    func outageWithoutTableThrows() async throws {
        await noaa.setError(.networkUnavailable)
        await #expect(throws: AppError.networkUnavailable) { try await weekAhead() }
    }

    @Test("An empty answer is not saved")
    func emptyIsNotSaved() async throws {
        await noaa.setExtremes([])
        #expect(try await weekAhead().isEmpty)
        await noaa.setExtremes(Self.tides(days: 40))
        #expect(try await weekAhead().isEmpty == false)
    }

    @Test("Looking at an old window does not replace the table")
    func pastSpanLeavesTheTable() async throws {
        _ = try await weekAhead()
        _ = try? await sut.extremes(
            stationId: "9414290",
            from: Self.epoch.addingTimeInterval(-20 * Self.day),
            to: Self.epoch.addingTimeInterval(-19 * Self.day)
        )
        _ = try await weekAhead()
        #expect(await noaa.extremesCallCount == 2, "one for the table, one for the old span")
    }
}
