//
//  Provenance_B.swift — PROTOTYPE, Phase 3.5 only.
//
//  B, in one sentence: **a statement — one sentence says where the numbers came
//  from in plain language, and the raw fields sit quietly beneath it for anyone
//  who wants to check.**
//
//  Structural position: prose-first. Optimises for the Window Chaser, who opens
//  this once to answer "can I trust this?" and never again — and who should not
//  have to assemble nine table rows into a conclusion. The fields are still all
//  present, just demoted to caption weight.
//
//  The real question this puts to the reviewer: is provenance a REFERENCE
//  surface (A) or a REASSURANCE surface (B)? The thesis says confidence comes
//  from showing your work, not from reassurance — which argues for A. But it
//  also says the app must be legible in under two seconds at low brightness,
//  which argues for B. That tension is exactly what a render resolves and an
//  argument does not.
//

#if DEBUG
import SwiftUI

struct ProvenancePrototypeB: View {
    var body: some View {
        PrototypeContainer {
            VStack(alignment: .leading, spacing: Spacing.l) {
                statement

                Divider().overlay(AppColors.border)

                fields

                Spacer(minLength: 0)

                Link("View on NOAA Tides & Currents", destination: noaaURL)
                    .font(AppFonts.footnote)
                    .foregroundStyle(AppColors.primary)
            }
            .padding(Spacing.l)
        }
    }

    /// The sentence does the work. Every fact in it is also in the field list
    /// below — nothing is stated here that cannot be checked there.
    private var statement: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            Text("Heights come from NOAA station Point Bonita, 4.1 km from this spot, on the MLLW datum.")
                .font(AppFonts.body)
                .foregroundStyle(AppColors.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            Text("Predictions fetched this morning at 03:14. Wind last updated 15:52, good until 16:22.")
                .font(AppFonts.body)
                .foregroundStyle(AppColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var fields: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            fieldLine("Station 9414815 · harmonic")
            fieldLine("America/Los_Angeles")
            fieldLine("Predictions 6 Aug 03:14 · forecast 6 Aug 15:52 · expires 16:22")
            fieldLine("Tide predictions from NOAA CO-OPS")
        }
    }

    private func fieldLine(_ text: String) -> some View {
        Text(text)
            .font(AppFonts.numeric(AppFonts.caption))
            .foregroundStyle(AppColors.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var noaaURL: URL {
        URL(string: "https://tidesandcurrents.noaa.gov/stationhome.html?id=9414815")
            ?? URL(filePath: "/")
    }
}
#endif
