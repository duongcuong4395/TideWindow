//
//  ProvenanceView.swift
//  TideWindow
//
//  §12.2 "Provenance" — station, datum, fetch times. R-1.2.2 · AP-05 · §0.5.4.
//
//  Entry: tapping the station chip on any screen showing a height.
//
//  The design vocabulary's Composition rule is that station, id and datum
//  appear INLINE wherever a height is shown, "never only behind a tap" — and
//  Spot Detail's header obeys it. This screen is the rest of the answer, not a
//  substitute for it: the inline line says WHICH station, this says how far
//  away it is, what its datum means, and when each number was last fetched.
//

import SwiftUI

struct ProvenanceView: View {
    @Environment(AppDependencies.self) private var deps

    let stationId: String

    @Environment(\.dismiss) private var dismiss

    @State private var station: Station?
    @State private var failed = false

    var body: some View {
        NavigationStack {
            content
                .seaChrome()
                .navigationTitle(Text("provenance.title"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(String(localized: "common.done.button")) { dismiss() }
                            .tint(AppColors.glass)
                    }
                }
        }
        .task { await load() }
    }

    private var content: some View {
        Group {
            if let station {
                loaded(station)
            } else if failed {
                EmptyStateView(
                    symbol: "antenna.radiowaves.left.and.right.slash",
                    headline: String(localized: "provenance.missing.headline"),
                    message: String(localized: "provenance.missing.body")
                )
            } else {
                TideSkeletonView()
                    .frame(height: AppTheme.curveHeight)
                    .padding(Spacing.l)
            }
        }
    }

    private func loaded(_ station: Station) -> some View {
        List {
            Section {
                LabelledValue(
                    label: String(localized: "provenance.station"),
                    value: station.name
                )
                LabelledValue(
                    label: String(localized: "provenance.id"),
                    value: station.id,
                    isNumeric: true
                )
                LabelledValue(
                    label: String(localized: "provenance.type"),
                    value: station.supportsContinuousPredictions
                        ? String(localized: "provenance.type.harmonic")
                        : String(localized: "provenance.type.subordinate")
                )
            } header: {
                Text("provenance.section.station")
                    .foregroundStyle(AppColors.primary)
            } footer: {
                // Not decoration: a subordinate station's heights are offsets
                // from a reference station, which is why its curve is coarser.
                Text(
                    station.supportsContinuousPredictions
                        ? String(localized: "provenance.type.harmonic.footer")
                        : String(localized: "provenance.type.subordinate.footer")
                )
                    .foregroundStyle(AppColors.textSecondary)
            }
            .listRowBackground(AppColors.surface)

            Section {
                LabelledValue(
                    label: String(localized: "provenance.datum"),
                    value: station.datum,
                    isNumeric: true
                )
            } header: {
                Text("provenance.section.datum")
                    .foregroundStyle(AppColors.primary)
            } footer: {
                // R-1.2.2: the datum FOLLOWS the station and is never
                // hardcoded. A Great Lakes station reads LWD, not MLLW, and a
                // height means nothing without knowing which zero it is above.
                Text(
                    String(
                        format: String(localized: "provenance.datum.footer.format"),
                        station.datum
                    )
                )
                    .foregroundStyle(AppColors.textSecondary)
            }
            .listRowBackground(AppColors.surface)

            Section {
                LabelledValue(
                    label: String(localized: "provenance.checked"),
                    value: station.isFromBundledSnapshot
                        ? String(localized: "provenance.checked.bundled")
                        : station.lastMetadataFetch
                            .formatted(date: .abbreviated, time: .shortened),
                    isNumeric: station.isFromBundledSnapshot == false
                )
            } header: {
                Text("provenance.section.freshness")
                    .foregroundStyle(AppColors.primary)
            } footer: {
                Text("provenance.checked.footer")
                    .foregroundStyle(AppColors.textSecondary)
            }
            .listRowBackground(AppColors.surface)
        }
        .onWater()
    }

    private func load() async {
        guard station == nil else { return }
        guard let found = try? await deps.stationIndex.station(id: stationId) else {
            failed = true
            return
        }
        station = found
    }
}

/// A label-and-value row that survives AX5 by stacking, like every other
/// two-column row in this app.
struct LabelledValue: View {
    let label: String
    let value: String
    var isNumeric = false

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.xs))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Spacing.s))

        layout {
            Text(verbatim: label)
                .font(AppFonts.body)
                .foregroundStyle(AppColors.textPrimary)
            if dynamicTypeSize.isAccessibilitySize == false { Spacer(minLength: Spacing.s) }
            Text(verbatim: value)
                .font(isNumeric ? AppFonts.body.monospacedDigit() : AppFonts.body)
                .foregroundStyle(AppColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}
