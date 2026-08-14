//
//  FactorBreakdownTests.swift
//  TideWindowTests
//
//  §5.6 · R-2.2.1 · RK-14.
//
//  The breakdown is the product's positioning made checkable: §0.5.2 rejects
//  the opaque rating every competitor ships, and RK-14 states the weights
//  openly "so users can see and challenge them". If the points do not add up to
//  the score, that promise is broken in the most visible possible way.
//

import Foundation
import Testing
@testable import TideWindow

@Suite("Factor breakdown — §5.6")
struct FactorBreakdownTests {

    private func rule(
        heightMin: Double? = nil, heightMax: Double? = nil,
        bearing: Double? = nil, light: LightPreference = .any
    ) -> WindowRule {
        WindowRule(
            id: UUID(), name: "R", presetKey: nil,
            stagePhase: .falling, stageFractionMin: 0.6, stageFractionMax: 1.0,
            heightMinMeters: heightMin, heightMaxMeters: heightMax,
            gustComfortKnots: 12, gustCutoffKnots: 20,
            preferredBearingDegrees: bearing, bearingArcDegrees: 90,
            cloudMaxPercent: 40, lightPreference: light, isCustom: false
        )
    }

    /// The three weighted contributions must sum to the score the screen shows.
    /// A breakdown whose parts do not reconstruct the whole is worse than no
    /// breakdown — it invites the user to check, and then fails the check.
    @Test("The three factor contributions sum to the displayed score")
    func contributionsSumToTheScore() {
        let scoring = ScoringUseCaseImpl()
        let epoch = Date(timeIntervalSince1970: 1_786_000_000)
        let window = TideWindow(
            id: UUID(), spotId: UUID(), startAt: epoch,
            endAt: epoch.addingTimeInterval(7200),
            midHeightMeters: 1.0, score: 0, verdict: .skip, confidence: .full,
            status: .derived, tideFactor: 0, windFactor: 0, conditionFactor: 0,
            rationale: "", scoredAt: epoch
        )
        let samples = [
            ForecastSample(
                id: UUID(), validAt: epoch.addingTimeInterval(1800),
                windSpeedMps: 3, windGustMps: 5, windFromDegrees: 315,
                cloudAreaFractionPercent: 10, airTemperatureCelsius: 15,
                expiresAt: epoch, fetchedAt: epoch
            ),
        ]
        let result = scoring.score(
            window: window, rule: rule(), samples: samples,
            coordinate: Coordinate(latitude: 37.8, longitude: -122.5), now: epoch
        )

        // Exactly the arithmetic the sheet performs, row by row.
        let tidePoints = Int((result.tideFactor * ScoringUseCaseImpl.tideWeight * 100).rounded())
        let windPoints = Int((result.windFactor * ScoringUseCaseImpl.windWeight * 100).rounded())
        let conditionPoints = Int((result.conditionFactor * ScoringUseCaseImpl.conditionWeight * 100).rounded())

        // Rounding each row independently can differ from rounding the sum by
        // at most one point per row; anything larger means the sheet is showing
        // a decomposition of a different number.
        #expect(abs(tidePoints + windPoints + conditionPoints - result.score) <= 2)
    }

    /// RK-14: the weights are stated openly. The row maxima ARE the weights, so
    /// they must be the ones the scoring engine actually uses — not a second
    /// copy that could drift.
    @Test("Row maxima come from the scoring engine's own weights")
    func rowMaximaAreTheRealWeights() {
        let maxima = [
            Int((ScoringUseCaseImpl.tideWeight * 100).rounded()),
            Int((ScoringUseCaseImpl.windWeight * 100).rounded()),
            Int((ScoringUseCaseImpl.conditionWeight * 100).rounded()),
        ]
        #expect(maxima == [50, 30, 20])
        #expect(maxima.reduce(0, +) == 100, "the three rows must be able to reach 100")
    }

    // MARK: - Rule restatement

    /// R-2.2.1: an unconstrained band scores 1.0 because the user did not ask
    /// about height. The sheet must SAY that, or a full-marks tide row on a
    /// rule with no height band reads as a bug.
    @Test("An unconstrained height band is described as 'any height'")
    func unconstrainedHeightIsExplained() {
        let detail = FactorBreakdownView.tideDetail(rule())
        #expect(detail.contains("any height"))
    }

    @Test("A one-sided height band is described by the side it has")
    func oneSidedBandsAreDescribed() {
        #expect(FactorBreakdownView.tideDetail(rule(heightMax: 0.6)).contains("at or below"))
        #expect(FactorBreakdownView.tideDetail(rule(heightMin: 1.2)).contains("at or above"))
    }

    @Test("A two-sided band shows both edges")
    func twoSidedBandShowsBoth() {
        let detail = FactorBreakdownView.tideDetail(rule(heightMin: 0.5, heightMax: 1.5))
        #expect(detail.contains("0.5"))
        #expect(detail.contains("1.5"))
    }

    /// The wind row restates BOTH thresholds, because R-2.2.2 makes the cutoff a
    /// hard `.skip` override — a user who sees only the comfort limit cannot
    /// explain a zero.
    @Test("The wind row states the comfort limit AND the hard cutoff")
    func windDetailStatesBothThresholds() {
        let detail = FactorBreakdownView.windDetail(rule())
        #expect(detail.contains("12"))
        #expect(detail.contains("20"), "the hard cutoff is what turns a good window into .skip")
    }

    /// AC12: the bearing is TEXT. An unmirrored arrow glyph under RTL points at
    /// the opposite compass bearing — a wrong answer, not a layout artefact.
    @Test("A preferred bearing is described in words, never as an arrow")
    func bearingIsTextual() {
        let detail = FactorBreakdownView.windDetail(rule(bearing: 315))
        #expect(detail.contains("NW"))
        for arrow in ["→", "←", "↑", "↓", "➡", "⬅"] {
            #expect(detail.contains(arrow) == false, "AC12: no directional glyph")
        }
    }

    /// A 100% ceiling is not a threshold. Saying "cloud under 100%" presents a
    /// non-constraint as one of the user's own settings, three lines below a
    /// tide row that correctly says "any height" for the same situation.
    @Test("An unconstrained cloud ceiling is described as 'any cloud'")
    func unconstrainedCloudIsExplained() {
        var unconstrained = rule()
        unconstrained.cloudMaxPercent = 100
        let detail = FactorBreakdownView.conditionDetail(unconstrained)
        #expect(detail.contains("any cloud"))
        #expect(detail.contains("100%") == false)
    }

    @Test("The condition row states cloud and light together")
    func conditionDetailCoversBoth() {
        #expect(FactorBreakdownView.conditionDetail(rule()).contains("40%"))
        #expect(FactorBreakdownView.conditionDetail(rule(light: .day)).contains("daylight"))
        #expect(FactorBreakdownView.conditionDetail(rule(light: .night)).contains("dark"))
    }
}
