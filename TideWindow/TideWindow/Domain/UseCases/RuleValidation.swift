//
//  RuleValidation.swift
//  TideWindow
//
//  E04-F01 AC2 · AC5. R-2.2.1 · R-2.2.2.
//
//  In the Domain layer, not the ViewModel, because these are properties of the
//  SCORING FORMULA rather than of the editing screen. A rule with a cutoff at
//  or below its comfort limit does not merely look wrong in a form — it makes
//  R-2.2.2's hard `.skip` override fire before the comfort ramp ever applies,
//  so every window at that spot scores zero and the user is told nothing.
//

import Foundation

enum RuleValidation {

    /// Every way a draft can be unusable. Enumerated rather than returning a
    /// bare Bool so the editor can focus the offending field (AC2).
    enum Failure: Equatable {
        case cutoffNotAboveComfort
        case heightBandInverted
        case stageFractionInverted

        /// AC2 names this copy exactly.
        var field: String {
            switch self {
            case .cutoffNotAboveComfort:  return "gustCutoffKnots"
            case .heightBandInverted:     return "heightMaxMeters"
            case .stageFractionInverted:  return "stageFractionMax"
            }
        }

        var reason: String {
            switch self {
            case .cutoffNotAboveComfort:
                return String(localized: "rule_editor.error.cutoff")
            case .heightBandInverted:
                return String(localized: "rule_editor.error.height_band")
            case .stageFractionInverted:
                return String(localized: "rule_editor.error.stage_fraction")
            }
        }

        var appError: AppError {
            .validationFailed(field: field, reason: reason)
        }
    }

    /// AC2's rule, and the two others the same argument produces.
    ///
    /// Returns ALL failures, not the first. A form that reveals its problems
    /// one at a time makes the user re-submit to discover the next one.
    static func failures(for rule: WindowRule) -> [Failure] {
        var failures: [Failure] = []

        // R-2.2.2: at or above the cutoff the verdict is `.skip` outright. If
        // the cutoff sits at or below the comfort limit there is no band left
        // in which a gust can be merely uncomfortable — the ramp is unreachable.
        if rule.gustCutoffKnots <= rule.gustComfortKnots {
            failures.append(.cutoffNotAboveComfort)
        }

        if let low = rule.heightMinMeters, let high = rule.heightMaxMeters, low > high {
            failures.append(.heightBandInverted)
        }

        if rule.stageFractionMin > rule.stageFractionMax {
            failures.append(.stageFractionInverted)
        }

        return failures
    }

    static func isValid(_ rule: WindowRule) -> Bool { failures(for: rule).isEmpty }
}
