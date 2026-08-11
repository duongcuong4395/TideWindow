//
//  Provenance_A.swift — PROTOTYPE, Phase 3.5 only.
//
//  A, in one sentence: **a datasheet — label on the left, monospaced value on
//  the right, hairline between every pair, nothing interpreted for you.**
//
//  Structural position: tabular. Optimises for the Coastal Surveyor, who will
//  check this against the official NOAA page field by field and needs the fields
//  to line up. Every value is monospaced so a column scan works. No prose.
//

#if DEBUG
import SwiftUI

struct ProvenancePrototypeA: View {
    private let fields: [(String, String)] = [
        ("Station", "Point Bonita"),
        ("Station ID", "9414815"),
        ("Type", "Harmonic"),
        ("Datum", "MLLW"),
        ("Distance", "4.1 km"),
        ("Time zone", "America/Los_Angeles"),
        ("Predictions fetched", "6 Aug, 03:14"),
        ("Forecast fetched", "6 Aug, 15:52"),
        ("Forecast expires", "6 Aug, 16:22"),
    ]

    var body: some View {
        PrototypeContainer {
            VStack(alignment: .leading, spacing: 0) {
                Text("Point Bonita")
                    .font(AppFonts.headline)
                    .foregroundStyle(AppColors.textPrimary)
                    .padding(.bottom, Spacing.l)

                ForEach(Array(fields.enumerated()), id: \.offset) { index, field in
                    row(label: field.0, value: field.1)
                    if index < fields.count - 1 {
                        Divider().overlay(AppColors.border)
                    }
                }

                Spacer(minLength: Spacing.l)

                Link("View on NOAA Tides & Currents", destination: noaaURL)
                    .font(AppFonts.footnote)
                    .foregroundStyle(AppColors.primary)

                Text("Tide predictions from NOAA CO-OPS")
                    .font(AppFonts.caption2)
                    .foregroundStyle(AppColors.textSecondary)
                    .padding(.top, Spacing.s)
            }
            .padding(Spacing.l)
        }
    }

    private func row(label: String, value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
                .font(AppFonts.subheadline)
                .foregroundStyle(AppColors.textSecondary)
            Spacer(minLength: Spacing.l)
            Text(value)
                .font(AppFonts.numeric(AppFonts.subheadline))
                .foregroundStyle(AppColors.textPrimary)
                .multilineTextAlignment(.trailing)
        }
        .frame(minHeight: 40)
        // One element per pair, so VoiceOver reads "Datum, MLLW" rather than
        // two disconnected fragments (AP-05).
        .accessibilityElement(children: .combine)
    }

    /// Constructed non-failably: a force-unwrapped URL literal is a real
    /// force-unwrap (FW-4), even when the string is obviously valid.
    private var noaaURL: URL {
        URL(string: "https://tidesandcurrents.noaa.gov/stationhome.html?id=9414815")
            ?? URL(filePath: "/")
    }
}
#endif
