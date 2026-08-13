//
//  MockAccessPointRepository.swift
//  TideWindow
//
//  Created alongside the implementation, same commit (Phase 4 Data-layer rule).
//

import Foundation

actor MockAccessPointRepository: AccessPointRepository {
    var pointsToReturn: [AccessPoint]
    var errorToThrow: AppError?
    private(set) var callCount = 0

    init(points: [AccessPoint] = []) {
        self.pointsToReturn = points
    }

    func setError(_ error: AppError?) { errorToThrow = error }
    func setPoints(_ points: [AccessPoint]) { pointsToReturn = points }

    func points(near spot: Spot, radiusMeters: Double) async throws -> [AccessPoint] {
        callCount += 1
        if let errorToThrow { throw errorToThrow }
        return pointsToReturn
    }
}
