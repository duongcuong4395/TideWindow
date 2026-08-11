//
//  MockForecastRepository.swift
//  TideWindow
//
//  Created alongside the implementation, same commit (Phase 4 Data-layer rule).
//

import Foundation

actor MockForecastRepository: ForecastRepository {
    var samplesToReturn: [ForecastSample]
    var errorToThrow: AppError?
    /// Seconds to stall before returning, for exercising the R-2.4.1 6 s
    /// fan-out deadline and cancellation.
    var delay: TimeInterval = 0
    private(set) var samplesCallCount = 0
    private(set) var invalidateCallCount = 0

    init(samples: [ForecastSample] = MockForecastRepository.calmDay()) {
        self.samplesToReturn = samples
    }

    /// Actors cannot have their state mutated from outside, so failure
    /// injection needs an isolated setter rather than a bare `var`.
    func setError(_ error: AppError?) {
        errorToThrow = error
    }

    func setSamples(_ samples: [ForecastSample]) {
        samplesToReturn = samples
    }

    func setDelay(_ seconds: TimeInterval) {
        delay = seconds
    }

    func samples(
        latitude: Double, longitude: Double, covering: DateInterval
    ) async throws -> [ForecastSample] {
        samplesCallCount += 1
        if delay > 0 {
            try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
        }
        if let errorToThrow { throw errorToThrow }
        return samplesToReturn.filter { covering.contains($0.validAt) }
    }

    func invalidate(spotId: UUID) async {
        invalidateCallCount += 1
    }

    /// Hourly samples across one day: light NW wind, clear sky. Deliberately
    /// benign, so a test that wants a bad factor sets it explicitly and the
    /// reason for a low score is visible in the test rather than in this file.
    static func calmDay(
        from epoch: Date = Date(timeIntervalSince1970: 1_786_000_000),
        hours: Int = 24
    ) -> [ForecastSample] {
        (0..<hours).map { hour in
            ForecastSample(
                id: UUID(),
                validAt: epoch.addingTimeInterval(Double(hour) * 3600),
                windSpeedMps: 3.0,          // ≈5.8 kt
                windGustMps: 4.5,           // ≈8.7 kt
                windFromDegrees: 315,       // NW
                cloudAreaFractionPercent: 10,
                airTemperatureCelsius: 16,
                expiresAt: epoch.addingTimeInterval(1800),
                fetchedAt: epoch
            )
        }
    }
}
