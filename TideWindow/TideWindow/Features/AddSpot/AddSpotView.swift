//
//  AddSpotView.swift
//  TideWindow
//
//  E01-F01, the three-step flow: place the pin → confirm the station → choose a
//  preset. Presented as `.sheet([.large])` with a dirty guard (§12.3 row 7).
//
//  This is the first screen authored against design-vocabulary.md, so the
//  compliance is spelled out — the other nine features copy this shape:
//   • station list is an unbroken flow on Tier 0, no card per row (R-1)
//   • exactly ONE accent element per step: the primary CTA
//   • emphasis by weight and position; selection by symbol, never by hue
//   • margin 16pt, section gap 24pt, rows minHeight 64pt
//   • every spring goes through AppMotion.respecting(_:reduceMotion:)
//

import MapKit
import SwiftUI

struct AddSpotView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dismiss) private var dismiss

    @State private var viewModel: AddSpotViewModel
    @State private var cameraPosition: MapCameraPosition
    @State private var showsDiscardDialog = false

    /// AC10 INTERRUPTED_FLOW: the step survives a 20-minute background, and no
    /// refresh is silently triggered on return.
    @SceneStorage("addSpot.step") private var restoredStep: Int = 1

    let onSaved: (Spot) -> Void
    let onPaywall: (String) -> Void

    init(
        viewModel: AddSpotViewModel,
        initialCoordinate: Coordinate? = nil,
        onSaved: @escaping (Spot) -> Void,
        onPaywall: @escaping (String) -> Void
    ) {
        _viewModel = State(initialValue: viewModel)
        self.onSaved = onSaved
        self.onPaywall = onPaywall
        // AC5: with permission denied the map centres on the continental US
        // rather than requesting location.
        let centre = initialCoordinate
            ?? Coordinate(latitude: 39.5, longitude: -98.35)
        _cameraPosition = State(initialValue: .region(MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: centre.latitude, longitude: centre.longitude),
            span: MKCoordinateSpan(latitudeDelta: initialCoordinate == nil ? 40 : 0.2,
                                   longitudeDelta: initialCoordinate == nil ? 40 : 0.2)
        )))
    }

    var body: some View {
        NavigationStack {
            content
                .background(AppColors.background)
                .navigationTitle(Text(String(localized: "add_spot.title")))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { toolbar }
                .safeAreaInset(edge: .bottom) { primaryAction }
        }
        // AC9 UNSAVED_CHANGES
        .interactiveDismissDisabled(viewModel.isDirty)
        .confirmationDialog(
            Text(String(localized: "add_spot.discard.title")),
            isPresented: $showsDiscardDialog,
            titleVisibility: .visible
        ) {
            Button(String(localized: "add_spot.discard.confirm"), role: .destructive) {
                dismiss()
            }
            Button(String(localized: "add_spot.discard.cancel"), role: .cancel) {}
        }
        .onAppear { restoredStep = viewModel.step.rawValue }
        .onChange(of: viewModel.step) { _, new in restoredStep = new.rawValue }
    }

    // MARK: - Content

    @ViewBuilder
    private var content: some View {
        switch viewModel.step {
        case .placeSpot:     placeSpotStep
        case .confirmStation: confirmStationStep
        case .choosePreset:  choosePresetStep
        }
    }

    // MARK: Step 1 — the pin

    private var placeSpotStep: some View {
        VStack(alignment: .leading, spacing: Spacing.l) {
            stepHeader(
                title: String(localized: "add_spot.step1.headline"),
                caption: String(localized: "add_spot.step1.caption")
            )

            TextField(String(localized: "add_spot.name.field"), text: $viewModel.name)
                .font(AppFonts.body)
                .textInputAutocapitalization(.words)
                .submitLabel(.next)
                .padding(.vertical, Spacing.m)
                .padding(.horizontal, Spacing.l)
                .surfaceTier(.raised)
                .accessibilityLabel(Text(String(localized: "add_spot.name.field")))

            // The map is the only element allowed to ignore the safe area, and
            // it does NOT mirror under RTL — maps are geographic, not
            // directional (AC12, §20.6).
            MapReader { proxy in
                Map(position: $cameraPosition) {
                    if let coordinate = viewModel.coordinate {
                        Marker(viewModel.name.isEmpty
                               ? String(localized: "add_spot.pin.default")
                               : viewModel.name,
                               systemImage: "mappin.and.ellipse",
                               coordinate: CLLocationCoordinate2D(
                                   latitude: coordinate.latitude,
                                   longitude: coordinate.longitude))
                        // NOT accent. The vocabulary allows the Window Band plus
                        // at most ONE accent control per screen, and on this
                        // screen that budget belongs to the primary CTA. A pin
                        // is a location, not an action — tinting it amber would
                        // put two competing accent masses on one screen, which
                        // is the specific thing SpotDetail/A was marked down for
                        // during the Phase 3.5 review.
                        .tint(AppColors.primary)
                    }
                }
                .onTapGesture { point in
                    guard let tapped = proxy.convert(point, from: .local) else { return }
                    viewModel.coordinate = Coordinate(
                        latitude: tapped.latitude, longitude: tapped.longitude
                    )
                    HapticFeedback.impact(.light)
                }
            }
            .clipShape(.rect(cornerRadius: AppTheme.Radius.card))
            .frame(maxHeight: .infinity)

            if viewModel.isLocationAuthorised == false {
                // AC5: appears ONCE as an inline footnote, never as an alert,
                // and the "Use my location" button is hidden entirely rather
                // than shown-and-failing.
                Text(String(localized: "error.geo.location_denied"))
                    .font(AppFonts.footnote)
                    .foregroundStyle(AppColors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, Spacing.l)
        .padding(.top, Spacing.l)
    }

    // MARK: Step 2 — the station

    private var confirmStationStep: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) {
                stepHeader(
                    title: String(localized: "add_spot.step2.headline"),
                    // §5.6: the "Breaking" mental-model bridge — a spot is bound
                    // to a station up to 40 km away, and the user must learn it
                    // here rather than discover it from a wrong-looking tide.
                    caption: String(localized: "add_spot.step2.caption")
                )

                switch viewModel.state {
                case .idle, .loading:
                    TideSkeletonView()
                        .frame(height: 120)

                case .error(let error):
                    ErrorStateView(
                        headline: error.errorDescription ?? "",
                        retryTitle: String(localized: "error.recovery.move_the_pin"),
                        retry: { viewModel.back() }
                    )

                case .empty:
                    EmptyStateView(
                        symbol: "mappin.slash",
                        headline: String(localized: "station_picker.empty.headline"),
                        ctaTitle: String(localized: "error.recovery.move_the_pin"),
                        ctaAction: { viewModel.back() }
                    )

                case .loaded(let candidates):
                    stationList(candidates)
                }
            }
            .padding(.horizontal, Spacing.l)
            .padding(.top, Spacing.l)
        }
    }

    /// R-1: unbroken flow, no card per row. The only rule in the list is the
    /// hairline BETWEEN rows, which is separation, not elevation.
    private func stationList(_ candidates: [StationCandidate]) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(candidates.enumerated()), id: \.element.id) { index, candidate in
                StationRow(
                    candidate: candidate,
                    isSelected: viewModel.selectedStationId == candidate.station.id,
                    unitSystem: .metric,
                    onSelect: {
                        viewModel.selectedStationId = candidate.station.id
                        HapticFeedback.impact(.light)
                    }
                )
                .animation(
                    AppMotion.respecting(AppMotion.listItemAppear, reduceMotion: reduceMotion)
                        // H-05: stagger caps at 6; items past it appear at once.
                        .delay(index < AppMotion.staggerCap
                               ? Double(index) * AppMotion.staggerInterval : 0),
                    value: candidates.count
                )

                if index < candidates.count - 1 {
                    Divider().overlay(AppColors.border)
                }
            }
        }
    }

    // MARK: Step 3 — the preset

    private var choosePresetStep: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) {
                stepHeader(
                    title: String(localized: "add_spot.step3.headline"),
                    caption: String(localized: "add_spot.step3.caption")
                )

                VStack(spacing: 0) {
                    ForEach(Array(RulePreset.all.enumerated()), id: \.element.key) { index, preset in
                        presetRow(preset)
                        if index < RulePreset.all.count - 1 {
                            Divider().overlay(AppColors.border)
                        }
                    }
                }
            }
            .padding(.horizontal, Spacing.l)
            .padding(.top, Spacing.l)
        }
    }

    private func presetRow(_ preset: RulePreset) -> some View {
        Button {
            viewModel.selectedPresetKey = preset.key
            HapticFeedback.impact(.light)
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.m) {
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(preset.title)
                        .font(viewModel.selectedPresetKey == preset.key
                              ? AppFonts.headline : AppFonts.subheadline)
                        .foregroundStyle(AppColors.textPrimary)
                    // §5.6: preset names use the user's vocabulary and state the
                    // exact thresholds, so the rule is never opaque.
                    Text(preset.thresholds)
                        .font(AppFonts.numeric(AppFonts.footnote))
                        .foregroundStyle(AppColors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: Spacing.s)
                Image(systemName: viewModel.selectedPresetKey == preset.key
                      ? "checkmark.circle.fill" : "circle")
                    .font(.body.weight(AppFonts.symbolWeight))
                    .foregroundStyle(viewModel.selectedPresetKey == preset.key
                                     ? AppColors.textPrimary : AppColors.border)
            }
            .padding(.vertical, Spacing.m)
            .frame(minHeight: AppTheme.rowHeight, alignment: .center)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    // MARK: - Shared chrome

    private func stepHeader(title: String, caption: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            StepDots(current: viewModel.step.rawValue, total: AddSpotViewModel.Step.allCases.count)
            Text(title)
                .appTitle2()
                .foregroundStyle(AppColors.textPrimary)
            Text(caption)
                .font(AppFonts.body)
                .foregroundStyle(AppColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button(String(localized: "common.cancel.button")) {
                if viewModel.isDirty { showsDiscardDialog = true } else { dismiss() }
            }
        }
    }

    /// The ONE accent element on every step (Type & emphasis).
    private var primaryAction: some View {
        Button(primaryActionTitle) {
            Task { await performPrimaryAction() }
        }
        .buttonStyle(PrimaryButtonStyle(
            isLoading: viewModel.state.isLoading || viewModel.isSubmitting,
            reduceMotion: reduceMotion
        ))
        // AC4: disabled synchronously from the first tap.
        .disabled(isPrimaryDisabled)
        .padding(.horizontal, Spacing.l)
        .padding(.bottom, Spacing.s)
    }

    private var primaryActionTitle: String {
        viewModel.step == .choosePreset
            ? String(localized: "common.save.button")
            : String(localized: "add_spot.next.button")
    }

    private var isPrimaryDisabled: Bool {
        if viewModel.isSubmitting { return true }
        switch viewModel.step {
        case .placeSpot:      return viewModel.coordinate == nil || viewModel.name.isEmpty
        case .confirmStation: return viewModel.selectedStationId == nil
        case .choosePreset:   return viewModel.selectedPresetKey == nil
        }
    }

    private func performPrimaryAction() async {
        switch viewModel.step {
        case .placeSpot:
            await viewModel.bindStation()
        case .confirmStation:
            viewModel.advanceToPresets()
        case .choosePreset:
            switch await viewModel.save() {
            case .saved(let spot):
                HapticFeedback.notification(.success)
                onSaved(spot)
                dismiss()
            case .blockedByEntitlement(let reason):
                onPaywall(reason)
            case .failed:
                HapticFeedback.notification(.error)
            case nil:
                break   // already in flight
            }
        }
    }
}

/// The three presets from §5.3 onboarding step 3, each stated in plain language
/// with its exact thresholds visible.
struct RulePreset: Identifiable, Equatable {
    let key: String
    let title: String
    let thresholds: String

    var id: String { key }

    static let all: [RulePreset] = [
        .init(key: "last_of_the_ebb",
              title: String(localized: "preset.last_of_the_ebb.title"),
              thresholds: String(localized: "preset.last_of_the_ebb.thresholds")),
        .init(key: "deep_minus_tide",
              title: String(localized: "preset.deep_minus_tide.title"),
              thresholds: String(localized: "preset.deep_minus_tide.thresholds")),
        .init(key: "dawn_glass_off",
              title: String(localized: "preset.dawn_glass_off.title"),
              thresholds: String(localized: "preset.dawn_glass_off.thresholds")),
    ]
}
