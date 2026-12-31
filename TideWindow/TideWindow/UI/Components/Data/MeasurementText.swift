//
//  MeasurementText.swift
//  TideWindow
//
//  AP-05, finally built. The design direction has required this since Phase 2.5:
//
//  > "No numeral reaches the screen except through `MeasurementText`, which
//  >  binds value + unit + datum + observation time into one accessibility
//  >  element. A bare '1.2' anywhere is a P0 defect, not a polish item."
//  >  *(a height without MLLW attached is not a NOAA number, it is a number;
//  >  this is what makes the app survive being checked)*
//
//  It did not exist. The intent was met by hand in the two places that mattered
//  most — `SpotDetailView.readoutColumn` and `StationRow` — and nothing stopped
//  the next numeral being written bare, which is exactly what the component was
//  specified to prevent by making the styled form the path of least resistance.
//
//  SCOPE. This is for MEASUREMENTS: a predicted quantity that
//  carries a unit and, for heights, a datum. A score is NOT a measurement — it
//  is derived, dimensionless, and the factor breakdown is where it justifies
//  itself. Wrapping a score here would attach a provenance it does not have.
//

import SwiftUI

struct MeasurementText: View {

    enum Emphasis {
        /// The scrubbed readouts on Spot Detail — the numbers being read.
        case prominent
        /// Inline in a row or a sentence.
        case inline

        var valueFont: Font {
            switch self {
            case .prominent: return AppFonts.numericTitle2
            case .inline:    return AppFonts.numeric(AppFonts.body)
            }
        }
    }

    /// Already formatted. The caller decides precision, because "1.2 m" and
    /// "1.24 m" are different claims about the data and only the caller knows
    /// which one the source supports.
    let value: String
    let unit: String

    /// R-1.2.2. Present for HEIGHTS and absent for everything else — a gust in
    /// knots has no datum, and inventing one would be worse than omitting it.
    var datum: String?

    /// For wind: the compass point it blows from, as written on screen.
    var from: String?

    /// The time the value is predicted for. The app has no gauge readings, so
    /// this is never the time something was measured.
    var predictedFor: Date?
    var timeZoneIdentifier: String?
    var deviceTimeZone = TimeZone.autoupdatingCurrent
    /// Off when the reading beside it already shows the same time. The time is
    /// spoken either way, because each reading is its own element (AP-05).
    var showsTime = true

    var emphasis: Emphasis = .inline

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.xs) {
                Text(verbatim: value)
                    .font(emphasis.valueFont)
                    .foregroundStyle(AppColors.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                Text(verbatim: unitAndDatum)
                    .font(AppFonts.footnote)
                    .foregroundStyle(AppColors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .fixedSize(horizontal: false, vertical: true)

            if showsTime, let caption = timeCaption {
                Text(verbatim: caption)
                    .font(AppFonts.footnote)
                    .foregroundStyle(AppColors.textSecondary)
            }
        }
        // The whole point: ONE element. VoiceOver reads "1.2 metres above MLLW,
        // predicted, at 09:42" as a sentence, rather than landing on a bare "1.2"
        // and requiring the user to swipe twice to learn what it measures.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: accessibilityDescription))
    }

    /// Visually the datum rides with the unit — "m MLLW" — because they are one
    /// fact: a height is meaningless without the zero it is measured from.
    private var unitAndDatum: String {
        guard let detail = datum ?? from, detail.isEmpty == false else { return unit }
        return "\(unit) \(detail)"
    }

    private var timeCaption: String? {
        guard let predictedFor else { return nil }
        // R-2.3.1: times are shown in the SPOT'S STATION zone, not the device's.
        // A user in California reading a Maine spot must see the Maine time, or
        // the number describes a moment they cannot act on.
        //
        // `formatter.timeZone = zone` assigns the PROPERTY. `.timeZone(_:)` is
        // a different thing — it appends a time-zone SYMBOL to the output — and
        // reaching for it is the mistake this comment exists to stop repeating.
        var formatter = Date.FormatStyle.dateTime.hour().minute()
        guard let timeZoneIdentifier, let zone = TimeZone(identifier: timeZoneIdentifier) else {
            return predictedFor.formatted(formatter)
        }
        formatter.timeZone = zone
        return zone.naming(predictedFor.formatted(formatter), at: predictedFor, device: deviceTimeZone)
    }

    /// Spelled out rather than abbreviated: VoiceOver reads "m" as the letter
    /// and "kt" as "kaytee", neither of which is a unit.
    var accessibilityDescription: String {
        var spoken = "\(value) \(Self.spokenUnit(unit))"
        if let datum, datum.isEmpty == false {
            spoken += " " + String(format: String(localized: "measurement.above.format"), datum)
        }
        if let from {
            spoken += " " + String(format: String(localized: "measurement.from.format"), SpokenWind.expand(from))
        }
        if let caption = timeCaption {
            spoken += ", " + String(format: String(localized: "measurement.predicted.format"), caption)
        }
        return spoken
    }

    // MARK: - Test seams
    //
    // The rendered output of a View is not inspectable, and AP-05 is a rule
    // about what a numeral CARRIES rather than how it looks. These expose the
    // three derived strings so the rule can be asserted instead of eyeballed.

    var unitAndDatumForTesting: String { unitAndDatum }
    var timeCaptionForTesting: String? { timeCaption }
    var accessibilityDescriptionForTesting: String { accessibilityDescription }

    static func spokenUnit(_ unit: String) -> String {
        switch unit {
        case "m":  return String(localized: "unit.metres.spoken")
        case "%":  return String(localized: "unit.percent.spoken")
        default:   return SpokenWind.expand(unit)
        }
    }
}
