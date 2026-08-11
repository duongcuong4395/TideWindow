//
//  MockTidePredictionRepository.swift
//  TideWindow
//
//  Created alongside the implementation, same commit (Phase 4 Data-layer rule).
//

import Foundation

actor MockTidePredictionRepository: TidePredictionRepository {
    var extremesToReturn: [TideExtreme]
    var errorToThrow: AppError?
    private(set) var extremesCallCount = 0
    private(set) var refreshCallCount = 0

    init(extremes: [TideExtreme] = MockTidePredictionRepository.oneDay()) {
        self.extremesToReturn = extremes
    }

    /// Actors cannot have their state mutated from outside, so failure
    /// injection needs an isolated setter rather than a bare `var`.
    func setError(_ error: AppError?) {
        errorToThrow = error
    }

    func setExtremes(_ extremes: [TideExtreme]) {
        extremesToReturn = extremes
    }

    func extremes(stationId: String, from: Date, to: Date) async throws -> [TideExtreme] {
        extremesCallCount += 1
        if let errorToThrow { throw errorToThrow }
        return extremesToReturn.filter { $0.timestamp >= from && $0.timestamp <= to }
    }

    func continuous(stationId: String, around: Date) async throws -> [TideExtreme] {
        if let errorToThrow { throw errorToThrow }
        return extremesToReturn
    }

    func refresh(stationId: String, horizonDays: Int) async throws {
        refreshCallCount += 1
        if let errorToThrow { throw errorToThrow }
    }

    /// A plain semidiurnal day at 6-hour spacing — the shape R-2.1.1 is written
    /// against, with realistic heights for a US Pacific station.
    static func oneDay(
        from epoch: Date = Date(timeIntervalSince1970: 1_786_000_000)
    ) -> [TideExtreme] {
        func extreme(_ minutes: Double, _ height: Double, _ kind: ExtremeKind) -> TideExtreme {
            TideExtreme(
                id: UUID(), timestamp: epoch.addingTimeInterval(minutes * 60),
                heightMeters: height, kind: kind, datum: "MLLW", fetchedAt: epoch
            )
        }
        return [
            extreme(0, 0.2, .low), extreme(360, 1.8, .high),
            extreme(720, 0.3, .low), extreme(1080, 1.9, .high),
        ]
    }
}
