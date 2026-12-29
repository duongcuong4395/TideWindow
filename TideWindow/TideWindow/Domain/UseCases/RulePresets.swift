//
//  RulePresets.swift
//  TideWindow
//
//  The three §5.3 onboarding presets as real `WindowRule` values.
//
//  Until now `RulePreset` existed only in `AddSpotView` as three display
//  strings, and `AddSpotViewModel.selectedPresetKey` was captured, validated
//  for step advancement, and then dropped: the user's rule choice — the last
//  step of onboarding, and the thing §0.5.2 says the product actually sells —
//  was never persisted and nothing could score against it.
//
//  ⚠️ THRESHOLD PROVENANCE. The PRD never states these numbers. Where the
//  user-facing copy in `Localizable.xcstrings` states a threshold, THAT is the
//  contract and the value below matches it exactly — a preset that scores
//  differently from what its own description says is the app lying to the user
//  about a decision they are making. The PO reviewed all three presets on
//  2026-12-28; none has been tested in the field yet.
//

import Foundation

enum RulePresets {

    static let allKeys = ["last_of_the_ebb", "deep_minus_tide", "dawn_glass_off"]

    /// - Returns: nil for an unrecognised key, so a stored preset key from a
    ///   future version degrades to "no rule" rather than to a silently wrong
    ///   one. A wrong rule scores every window confidently and incorrectly.
    static func rule(for key: String, id: UUID = UUID()) -> WindowRule? {
        switch key {
        case "last_of_the_ebb":  return lastOfTheEbb(id: id)
        case "deep_minus_tide":  return deepMinusTide(id: id)
        case "dawn_glass_off":   return dawnGlassOff(id: id)
        default:                 return nil
        }
    }

    /// "Falling tide, final 40% · gust under 12 kt, no Go above 16,
    /// never above 20"
    ///
    /// Every number here is stated in the copy. `stageFractionMin` 0.6 IS
    /// "final 40%" — the fraction runs from the start of the falling segment.
    static func lastOfTheEbb(id: UUID = UUID()) -> WindowRule {
        WindowRule(
            id: id,
            name: String(localized: "preset.last_of_the_ebb.title"),
            presetKey: "last_of_the_ebb",
            stagePhase: .falling,
            stageFractionMin: 0.6, stageFractionMax: 1.0,
            heightMinMeters: nil, heightMaxMeters: nil,
            gustComfortKnots: 12, gustCutoffKnots: 20,
            preferredBearingDegrees: nil, bearingArcDegrees: 45,
            cloudMaxPercent: 100, lightPreference: .any,
            isCustom: false
        )
    }

    /// "Low slack, height at or below 0.0 m MLLW · gust under 15 kt, no Go
    /// above 20, never above 25"
    ///
    /// The 25 kt cutoff was invented by the implementation and approved by the
    /// PO on 2026-12-28.
    static func deepMinusTide(id: UUID = UUID()) -> WindowRule {
        WindowRule(
            id: id,
            name: String(localized: "preset.deep_minus_tide.title"),
            presetKey: "deep_minus_tide",
            stagePhase: .lowSlack,
            // R-2.1.1 ignores stageFraction for a slack phase — the window is a
            // fixed span centred on the extreme — but the range must stay valid.
            stageFractionMin: 0.0, stageFractionMax: 1.0,
            heightMinMeters: nil, heightMaxMeters: 0.0,
            gustComfortKnots: 15, gustCutoffKnots: 25,
            preferredBearingDegrees: nil, bearingArcDegrees: 45,
            cloudMaxPercent: 100, lightPreference: .any,
            isCustom: false
        )
    }

    /// "Rising tide, middle half · first 3 h after sunrise · gust under 8 kt,
    /// no Go above 11, never above 14 · cloud under 40%"
    ///
    /// Approved by the PO on 2026-12-28, replacing high slack in daylight. The
    /// name says dawn, so the light is a requirement. "Glass-off" names a wind
    /// condition and no tide stage; mid-rise was chosen because surf is commonly
    /// described as better while the water is moving than at either extreme.
    /// Rising over falling, and the three hours, are judgement calls with no
    /// field data behind them yet.
    static func dawnGlassOff(id: UUID = UUID()) -> WindowRule {
        WindowRule(
            id: id,
            name: String(localized: "preset.dawn_glass_off.title"),
            presetKey: "dawn_glass_off",
            stagePhase: .rising,
            stageFractionMin: 0.25, stageFractionMax: 0.75,
            heightMinMeters: nil, heightMaxMeters: nil,
            gustComfortKnots: 8, gustCutoffKnots: 14,
            preferredBearingDegrees: nil, bearingArcDegrees: 45,
            cloudMaxPercent: 40, lightPreference: .dawn,
            isCustom: false
        )
    }

    /// The rule a spot falls back to when its own rule cannot be loaded.
    ///
    /// Not "score nothing": a spot with no rule would vanish from the ranked
    /// list with no explanation, which reads as the app losing the user's spot.
    static var fallback: WindowRule { lastOfTheEbb() }
}
