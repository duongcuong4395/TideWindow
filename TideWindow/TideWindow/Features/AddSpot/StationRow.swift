//
//  StationRow.swift
//  TideWindow
//
//  One candidate station in the step-2 list. PRD §13.1.
//
//  Vocabulary compliance, stated because this is the first list in the app and
//  the other nine features copy it:
//   • R-1 — NOT a card. Flat on Tier 0; the list is an unbroken flow.
//   • Selection is carried by WEIGHT plus a symbol, never by hue (Type & emphasis).
//   • Distance is `.monospacedDigit()` — it sits in a column and must compare
//     down the list without the digits shifting.
//   • Row is `minHeight` 64pt, never a fixed height, so it grows at AX1+.
//

import SwiftUI

struct StationRow: View {
    let candidate: StationCandidate
    let isSelected: Bool
    let unitSystem: UnitSystem
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.m) {
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(candidate.station.name)
                        .font(isSelected ? AppFonts.headline : AppFonts.subheadline)
                        .foregroundStyle(AppColors.textPrimary)
                        .lineLimit(2)

                    // Provenance inline, not behind a tap: station id and type
                    // are what the user is being asked to trust.
                    Text(secondaryLine)
                        .font(AppFonts.numeric(AppFonts.footnote))
                        .foregroundStyle(AppColors.textSecondary)
                }

                Spacer(minLength: Spacing.s)

                Text(formattedDistance)
                    .font(AppFonts.numeric(AppFonts.subheadline))
                    .foregroundStyle(AppColors.textSecondary)

                // The selection cue: a symbol, at the app's single symbol
                // weight. Not a tint, not a filled row background.
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.body.weight(AppFonts.symbolWeight))
                    .foregroundStyle(isSelected ? AppColors.textPrimary : AppColors.border)
            }
            .padding(.vertical, Spacing.m)
            .frame(minHeight: AppTheme.rowHeight, alignment: .center)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    /// R-1.2.1: a subordinate station cannot serve continuous predictions, so
    /// its curve is interpolated. Surfacing the type here means the user learns
    /// that before they commit, not when the curve looks different.
    private var secondaryLine: String {
        let kind = candidate.station.stationType == .harmonic
            ? String(localized: "station.type.harmonic")
            : String(localized: "station.type.subordinate")
        return "\(candidate.station.id) · \(kind)"
    }

    private var formattedDistance: String {
        let measurement = Measurement(value: candidate.distanceMeters, unit: UnitLength.meters)
        let target: UnitLength = unitSystem == .imperial ? .miles : .kilometers
        return measurement.converted(to: target)
            .formatted(.measurement(width: .abbreviated,
                                    usage: .asProvided,
                                    numberFormatStyle: .number.precision(.fractionLength(1))))
    }

    /// §19.1 reading order: name, id, distance, station type, selection state —
    /// one element, so VoiceOver reads it as a sentence.
    private var accessibilityLabel: String {
        var parts = [candidate.station.name, candidate.station.id, formattedDistance, secondaryLine]
        if isSelected { parts.append(String(localized: "common.selected")) }
        return parts.joined(separator: ", ")
    }
}

/// Three dots, `.footnote`, filled = current. No animation on advance beyond the
/// screen transition itself — progress is shown so the user knows the setup is
/// short, not to manufacture momentum (§5.5).
struct StepDots: View {
    let current: Int
    let total: Int

    var body: some View {
        HStack(spacing: Spacing.s) {
            ForEach(1...total, id: \.self) { index in
                Circle()
                    .fill(index == current ? AppColors.textPrimary : AppColors.border)
                    .frame(width: 6, height: 6)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(String(localized: "add_spot.step_indicator")))
        .accessibilityValue(Text("\(current)/\(total)"))
    }
}
