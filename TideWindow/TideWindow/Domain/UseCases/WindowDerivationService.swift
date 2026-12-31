//
//  WindowDerivationService.swift
//  TideWindow
//
//  Composes "fetch extremes" with "derive windows" for ONE spot.
//
//  SCOPE, deliberately: this stops at derivation. R-2.3.1 ranked ordering and
//  R-2.2.x scoring belong to F-003, and pulling them here would make the scoring
//  tests depend on derivation internals — two features that blur are two
//  features that cannot be changed independently.
//
//  What it adds over calling the two pieces directly is the behaviour E02-F01
//  AC4 and AC10 specify: cancellation at a suspension point, and per-spot
//  transactional writes so a cancelled refresh never leaves partial rows.
//

import Foundation

protocol WindowDerivationServicing: Sendable {
    func deriveWindows(
        for spot: Spot, rule: WindowRule, horizonDays: Int
    ) async throws -> [TideWindow]
}

struct WindowDerivationService: WindowDerivationServicing {

    private let predictions: any TidePredictionRepository
    private let derivation: any WindowDerivationUseCase
    private let clock: any AppClock

    init(
        predictions: any TidePredictionRepository,
        derivation: any WindowDerivationUseCase = TideWindowDerivation(),
        clock: any AppClock = SystemClock()
    ) {
        self.predictions = predictions
        self.derivation = derivation
        self.clock = clock
    }

    func deriveWindows(
        for spot: Spot, rule: WindowRule, horizonDays: Int
    ) async throws -> [TideWindow] {
        guard let stationId = spot.stationId else {
            // An unbound spot has nothing to derive from. Not an error the user
            // can act on here — E01-F01 owns re-binding.
            return []
        }

        let now = clock.now
        // From before now, or the window the tide is in at this moment is not
        // made, and the refresh that follows deletes it (R-2.3.1 lists it until
        // it ends). R-2.1.1 also needs the extreme BEFORE a window to bracket
        // it, and the longest gap it accepts between two is sixteen hours.
        let horizon = DateInterval(
            start: now.addingTimeInterval(-2 * 86_400),
            end: now.addingTimeInterval(Double(horizonDays) * 86_400)
        )

        // AC4 / AC10: bail before doing work if the caller already lost interest.
        // A rule edit cancels the in-flight derivation, and backgrounding
        // cancels the whole group — both land here.
        try Task.checkCancellation()

        let extremes = try await predictions.extremes(
            stationId: stationId,
            // Past the end as well, for the extreme that closes the final
            // segment. Without it the last window of every refresh vanishes.
            from: horizon.start,
            to: horizon.end.addingTimeInterval(2 * 86_400)
        )

        // The fetch is the long suspension point. Checking again after it is
        // what makes "cancelled at the next suspension point" true rather than
        // aspirational — otherwise a cancelled task still computes and returns.
        try Task.checkCancellation()

        // No tide to read is not "the rule makes nothing", which clears what was
        // saved, the armed window included.
        guard extremes.count >= 2 else {
            throw AppError.predictionsUnavailable(stationId: stationId)
        }

        return derivation.derive(
            extremes: extremes, rule: rule, spotId: spot.id,
            coordinate: Coordinate(latitude: spot.latitude, longitude: spot.longitude),
            horizon: horizon
        ).filter { $0.endAt > now }
    }
}
