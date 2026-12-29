//
//  FallbackForecastRepository.swift
//  TideWindow
//

import Foundation

/// Asks the first source, and the second only when the first fails.
///
/// In the app that is the National Weather Service, then MET Norway, which
/// covers the few stations outside the US and any outage. MET Norway has no
/// gusts there, so what it scores is an estimate and never a Go (R-2.2.1).
struct FallbackForecastRepository: ForecastRepository {
    let primary: any ForecastRepository
    let fallback: any ForecastRepository

    func samples(
        latitude: Double, longitude: Double, covering: DateInterval
    ) async throws -> [ForecastSample] {
        do {
            return try await primary.samples(
                latitude: latitude, longitude: longitude, covering: covering
            )
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            return try await fallback.samples(
                latitude: latitude, longitude: longitude, covering: covering
            )
        }
    }

    func invalidate(spotId: UUID) async {
        await primary.invalidate(spotId: spotId)
        await fallback.invalidate(spotId: spotId)
    }
}
