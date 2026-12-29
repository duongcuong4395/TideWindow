//
//  FactorBreakdownView.swift
//  TideWindow
//
//  E02-F03 Tier 3 · §5.6 · R-2.2.1 · RK-14.
//
//  §5.6: "Tapping any score opens the factor breakdown showing each factor's
//  contribution IN POINTS. No score is ever shown without that breakdown one tap
//  away."
//
//  This is the screen the product's positioning rests on. §0.5.2 rejects the
//  opaque 1-to-10 rating every competitor ships; the difference is not that our
//  number is better, it is that it can be TAKEN APART. RK-14 goes further and
//  states the weights openly "so users can see and challenge them" — so the
//  0.50 / 0.30 / 0.20 split is printed, not hidden behind the arithmetic.
//
//  AC12 (RTL): the columns mirror, and the wind bearing is TEXT — never an
//  arrow glyph, which under RTL would point at the opposite compass bearing.
//

import SwiftUI

struct FactorBreakdownView: View {
    let window: TideWindow
    let rule: WindowRule
    let onEditRule: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                header
                rows
                if window.confidence == .tideOnly { notice("factors.partial") }
                if window.confidence == .estimated { notice("factors.estimated") }
                if isCappedByWind { notice("factors.wind_cap") }
                editRule
            }
            .padding(Spacing.l)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .presentationDragIndicator(.visible)
        .background(AppColors.background)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(String(localized: "factors.title"))
                .font(AppFonts.headline)
                .foregroundStyle(AppColors.textPrimary)
            Text(String(localized: "factors.subtitle"))
                .font(AppFonts.footnote)
                .foregroundStyle(AppColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Text(String(format: String(localized: "factors.total.format"), window.score))
                .font(AppFonts.numericTitle2)
                .foregroundStyle(AppColors.textPrimary)
                .padding(.top, Spacing.xs)
        }
        .accessibilityElement(children: .combine)
    }

    /// Each factor's contribution IN POINTS out of its own weighted maximum, so
    /// the three rows visibly sum to the total. A percentage per factor would
    /// not add up to anything the user can check.
    private var rows: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            factorRow(
                title: String(localized: "factors.tide"),
                factor: window.tideFactor,
                weight: ScoringUseCaseImpl.tideWeight,
                detail: Self.tideDetail(rule)
            )
            factorRow(
                title: String(localized: "factors.wind"),
                factor: window.windFactor,
                weight: ScoringUseCaseImpl.windWeight,
                detail: Self.windDetail(rule)
            )
            factorRow(
                title: String(localized: "factors.condition"),
                factor: window.conditionFactor,
                weight: ScoringUseCaseImpl.conditionWeight,
                detail: Self.conditionDetail(rule)
            )
        }
    }

    private func factorRow(
        title: String, factor: Double, weight: Double, detail: String
    ) -> some View {
        let maximum = Int((weight * 100).rounded())
        let earned = Int((factor * weight * 100).rounded())

        // AC12 / the AX5 pattern this project has hit on three screens already.
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.xs))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Spacing.s))

        return VStack(alignment: .leading, spacing: Spacing.xs) {
            layout {
                Text(title)
                    .font(AppFonts.body)
                    .foregroundStyle(AppColors.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                if dynamicTypeSize.isAccessibilitySize == false {
                    Spacer(minLength: Spacing.s)
                }

                Text(String(format: String(localized: "factors.points.format"), earned, maximum))
                    .font(AppFonts.numeric(Font.body))
                    .foregroundStyle(AppColors.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            // The user's OWN thresholds, restated. §0.5.4: the score is
            // trustworthy because it is their rule applied, and they cannot
            // check that without seeing the rule.
            Text(detail)
                .font(AppFonts.footnote)
                .foregroundStyle(AppColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            // The same horizontal-track encoding as the ranked list, so the
            // vocabulary's "score is length on a shared track" holds here too.
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(AppColors.border)
                    Capsule()
                        .fill(AppColors.textSecondary)
                        .frame(width: proxy.size.width * max(0, min(1, factor)))
                }
            }
            .frame(height: AppTheme.scoreTrackHeight)
            .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title), \(earned) of \(maximum) points. \(SpokenWind.expand(detail))")
    }

    /// R-2.2.2: a score in the `.go` band that is not a `.go`, on data the app
    /// trusts, can only be the wind cap.
    private var isCappedByWind: Bool {
        window.verdict == .marginal
            && window.score >= ScoringUseCaseImpl.goThreshold
            && (window.confidence == .full || window.confidence == .stale)
    }

    /// R-2.2.3, EXPLAINED rather than merely flagged. A user who sees a capped
    /// score with no reason concludes the app is wrong; the sentence is what
    /// makes the cap read as caution rather than as a bug.
    private func notice(_ key: LocalizedStringResource) -> some View {
        Text(key)
            .font(AppFonts.footnote)
            .foregroundStyle(AppColors.warning)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// §22: the whole point of showing the breakdown is that the user can act
    /// on it. A read-only explanation would be a defence of the score rather
    /// than an invitation to correct it.
    private var editRule: some View {
        Button(String(localized: "factors.edit_rule")) {
            HapticFeedback.impact(.light)
            onEditRule()
        }
        .buttonStyle(SecondaryButtonStyle(reduceMotion: reduceMotion))
    }

    // MARK: - Rule restatement

    static func tideDetail(_ rule: WindowRule) -> String {
        let low = rule.heightMinMeters
        let high = rule.heightMaxMeters
        switch (low, high) {
        case let (low?, high?):
            return "\(rule.stagePhase.localizedDescription) · \(format(low))–\(format(high)) m"
        case let (low?, nil):
            return "\(rule.stagePhase.localizedDescription) · at or above \(format(low)) m"
        case let (nil, high?):
            return "\(rule.stagePhase.localizedDescription) · at or below \(format(high)) m"
        case (nil, nil):
            // An unconstrained band scores 1.0 — the user did not ask about
            // height, so height cannot count against the window (R-2.2.1).
            return "\(rule.stagePhase.localizedDescription) · any height"
        }
    }

    static func windDetail(_ rule: WindowRule) -> String {
        var text = "under \(format(rule.gustComfortKnots)) kt, never above \(format(rule.gustCutoffKnots))"
        if let bearing = rule.preferredBearingDegrees {
            // TEXT, not an arrow (AC12).
            text += " · from \(WindowsViewModel.compass(bearing)) ±\(Int(rule.bearingArcDegrees / 2))°"
        }
        return text
    }

    static func conditionDetail(_ rule: WindowRule) -> String {
        // A 100% ceiling constrains nothing, and "cloud under 100%" reads as a
        // real threshold the user set — UX-5. Same shape as the unconstrained
        // height band, which already says "any height". Seen in the render:
        // the tide row said "any height" while the condition row two lines
        // below it said "cloud under 100%" for the identical situation.
        let cloud = rule.cloudMaxPercent >= 100
            ? "any cloud"
            : "cloud under \(Int(rule.cloudMaxPercent))%"
        switch rule.lightPreference {
        case .any:   return cloud
        case .day:   return "\(cloud) · daylight"
        case .night: return "\(cloud) · after dark"
        case .dawn:  return "\(cloud) · first 3 h after sunrise"
        }
    }

    private static func format(_ value: Double) -> String {
        value == value.rounded() ? String(Int(value)) : String(format: "%.1f", value)
    }
}
