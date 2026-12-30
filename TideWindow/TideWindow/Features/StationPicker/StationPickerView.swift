//
//  StationPickerView.swift
//  TideWindow
//
//  E01-F01 AC3 · AC6. §12.2 "Station Picker".
//
//  UI Spec: "[Station row] / StationRow / selectable, shows name + ID +
//  distance in .footnote monospaced digits / AppMotion.listItemAppear /
//  impact(.light) on select".
//

import SwiftUI

struct StationPickerView: View {
    @Environment(AppDependencies.self) private var deps
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let spotId: UUID
    /// AC3's "Move the pin" — the caller decides what that means, because
    /// this screen is reached both from Add Spot step 2 and from Spot Detail.
    let onMovePin: () -> Void

    @State private var viewModel: StationPickerViewModel?
    @State private var appeared = false

    var body: some View {
        content
            .seaChrome()
            .navigationTitle(Text("station_picker.title"))
            .navigationBarTitleDisplayMode(.inline)
            .task { await start() }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel?.state ?? .idle {
        case .idle, .loading:
            skeleton
        case .loaded(let candidates):
            list(candidates)
        case .empty:
            EmptyStateView(
                symbol: "antenna.radiowaves.left.and.right.slash",
                headline: String(localized: "station_picker.empty.headline"),
                message: String(localized: "station_picker.empty.body")
            )
        case .error(let error):
            // AC3: "No NOAA tide station within 40 km of this spot." The
            // primary action is "Move the pin", not "Retry" — retrying cannot
            // change a distance.
            ErrorStateView(
                headline: error.errorDescription ?? String(localized: "windows.error.headline"),
                message: String(localized: "station_picker.out_of_range.body"),
                retryTitle: String(localized: "station_picker.move_pin")
            ) {
                onMovePin()
            }
        }
    }

    private var skeleton: some View {
        VStack(spacing: Spacing.m) {
            ForEach(0..<5, id: \.self) { _ in
                TideSkeletonView().frame(height: AppFontMetrics.headlineHeight * 2)
            }
            Spacer(minLength: 0)
        }
        .padding(Spacing.l)
    }

    private func list(_ candidates: [StationCandidate]) -> some View {
        List {
            Section {
                ForEach(Array(candidates.enumerated()), id: \.element.id) { index, candidate in
                    // The EXISTING `StationRow` from Add Spot step 2 — same
                    // list, same vocabulary rules (R-1 flat rows, selection by
                    // weight plus symbol never by hue, monospaced distance).
                    // I wrote a second one before grepping; this is the one
                    // that already carries those decisions.
                    StationRow(
                        candidate: candidate,
                        isSelected: viewModel?.selectedId == candidate.station.id,
                        unitSystem: .metric
                    ) {
                        HapticFeedback.impact(.light)
                        Task { await viewModel?.select(candidate) }
                    }
                    // R-1.1.1: out-of-range candidates are SHOWN but not
                    // selectable. Hiding them would leave a user whose nearest
                    // station is 41 km away staring at an empty list with no
                    // idea how close they came.
                    .disabled(candidate.isWithinBindingRange == false)
                    // ONE opacity: the stagger and the out-of-range dimming
                    // multiplied would make an out-of-range row fade in to 0.5
                    // and read as still loading.
                    .opacity(appeared ? (candidate.isWithinBindingRange ? 1 : 0.5) : 0)
                    .animation(
                        AppMotion.respecting(AppMotion.listItemAppear, reduceMotion: reduceMotion)
                            .delay(index < AppMotion.staggerCap
                                   ? Double(index) * AppMotion.staggerInterval : 0),
                        value: appeared
                    )
                }
                .listRowBackground(AppColors.surface)
            } header: {
                // Above the list: one tap changes the station, so what that
                // does has to be read first.
                Text("station_picker.explanation")
                    .font(AppFonts.footnote)
                    .foregroundStyle(AppColors.textSecondary)
                    .textCase(nil)
                    .padding(.bottom, Spacing.s)
            } footer: {
                // AC6: the bundled index may be stale. Binding still works —
                // this says when the list was last checked rather than
                // implying it is current.
                if let checked = viewModel?.indexLastChecked {
                    Text(
                        String(
                            format: String(localized: "station_picker.index_checked.format"),
                            checked.formatted(date: .abbreviated, time: .omitted)
                        )
                    )
                    .foregroundStyle(AppColors.textSecondary)
                }
            }
        }
        .listStyle(.insetGrouped)
        .onWater()
        .onAppear { appeared = true }
    }

    private func start() async {
        if viewModel == nil { viewModel = deps.makeStationPickerViewModel(spotId: spotId) }
        await viewModel?.load()
    }
}
