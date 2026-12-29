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
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.dismiss) private var dismiss

    @State private var viewModel: AddSpotViewModel
    @State private var cameraPosition: MapCameraPosition
    @State private var showsDiscardDialog = false

    // MARK: - AC10 INTERRUPTED_FLOW
    //
    // "Backgrounded for 20 minutes, the flow resumes at step 2 with the same
    // station selected and the same pin, restored from @SceneStorage, and no
    // network refresh is silently triggered on return."
    //
    // The step alone is not enough to satisfy that: resuming at step 2 needs the
    // pin, the name and the selected station too, or the user comes back to an
    // empty station list. All four are stored, and `restoreIfNeeded` re-derives
    // the candidate list from the BUNDLED index — local, so returning triggers
    // no network call, which is the other half of the AC.
    @SceneStorage("addSpot.step") private var storedStep: Int = 0
    @SceneStorage("addSpot.name") private var storedName: String = ""
    @SceneStorage("addSpot.lat") private var storedLatitude: Double = .nan
    @SceneStorage("addSpot.lon") private var storedLongitude: Double = .nan
    @SceneStorage("addSpot.station") private var storedStationId: String = ""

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
                .seaChrome()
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
        .task { await restoreIfNeeded() }
        .modifier(ScenePersistence(
            viewModel: viewModel,
            step: $storedStep, name: $storedName,
            latitude: $storedLatitude, longitude: $storedLongitude,
            stationId: $storedStationId
        ))
    }

    // MARK: - AC10 restore

    /// Rebuilds the flow from `@SceneStorage` after the app was backgrounded.
    ///
    /// Deliberately re-derives the station candidates rather than trying to
    /// serialise them: the index is bundled, so the re-derivation is local and
    /// costs no network call — which is the second half of AC10 ("no network
    /// refresh is silently triggered on return"). Serialising five stations into
    /// scene storage would be more code AND would go stale against a refreshed
    /// index snapshot.
    private func restoreIfNeeded() async {
        // Nothing stored, or we are already past step 1 on this launch.
        guard storedStep > AddSpotViewModel.Step.placeSpot.rawValue,
              viewModel.step == .placeSpot,
              storedLatitude.isNaN == false,
              storedLongitude.isNaN == false
        else { return }

        viewModel.name = storedName
        viewModel.coordinate = Coordinate(
            latitude: storedLatitude, longitude: storedLongitude
        )

        // Local re-bind: repopulates the candidate list and advances to step 2.
        await viewModel.bindStation()

        // Restore the user's CHOICE, which may not be the default nearest.
        if storedStationId.isEmpty == false,
           viewModel.candidates.contains(where: { $0.station.id == storedStationId }) {
            viewModel.selectedStationId = storedStationId
        }

        if storedStep == AddSpotViewModel.Step.choosePreset.rawValue {
            viewModel.advanceToPresets()
        }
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
        // Scrolls, like steps 2 and 3 already did. At AX5 this was a plain
        // VStack and the map — step 1's entire interaction — collapsed to ZERO
        // height, because it is sized `maxHeight: .infinity` and the expanded
        // text left nothing over. The screen said "Tap the map to drop a pin"
        // with no map on it. The primary action is pinned separately by
        // `.safeAreaInset`, so scrolling costs nothing.
        ScrollView {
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

            // §16.3 — the second input. Without it, a location-denied user
            // faces a continental-zoom map where a pin cannot practically be
            // placed inside the 40 km binding radius. Autocorrection off:
            // these are place names, not prose.
            HStack(spacing: Spacing.s) {
                Image(systemName: "magnifyingglass")
                    .font(.footnote.weight(AppFonts.symbolWeight))
                    .foregroundStyle(AppColors.textSecondary)

                TextField(String(localized: "add_spot.search.field"), text: $viewModel.searchQuery)
                    .font(AppFonts.body)
                    .submitLabel(.search)
                    .autocorrectionDisabled(true)
                    .textInputAutocapitalization(.words)
                    .onSubmit { Task { await viewModel.search() } }

                if viewModel.isSearching {
                    // The one sanctioned spinner shape (H-07 permits it inside a
                    // control, never for content).
                    ProgressView().controlSize(.small)
                }
            }
            .padding(.vertical, Spacing.m)
            .padding(.horizontal, Spacing.l)
            .surfaceTier(.raised)

            if viewModel.searchResults.isEmpty == false {
                searchResultsList
            }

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
            // A MINIMUM, not just a maximum. `maxHeight: .infinity` alone means
            // "take what is left", and at AX5 there is nothing left — the map
            // rendered at zero height and vanished from a screen whose only
            // instruction is to tap it.
            .frame(minHeight: AppTheme.minimumMapHeight, maxHeight: .infinity)

            // ERR-GEO-001 / AC3 / AC6 must be surfaced HERE.
            //
            // When binding fails the flow deliberately stays on step 1 so the pin
            // stays editable — but until this existed, staying put was ALL that
            // happened: the error lived only in step 2's ErrorStateView, which is
            // never reached on failure, so tapping Next appeared to do nothing.
            // Found by dropping a pin in Hudson Bay, which has no CO-OPS station
            // within 40 km. The ViewModel test asserted lastError was set and
            // passed; the View threw it away.
            if let error = viewModel.lastError {
                HStack(alignment: .firstTextBaseline, spacing: Spacing.s) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.footnote.weight(AppFonts.symbolWeight))
                        .foregroundStyle(AppColors.warning)
                    Text(error.errorDescription ?? "")
                        .font(AppFonts.footnote)
                        .foregroundStyle(AppColors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
                // §16.5: no .alert anywhere in this app — every error has an
                // inline recovery surface, and the recovery here is literally
                // "move the pin", which the map above already affords.
            }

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
    }

    /// R-1: flat rows on Tier 0, hairline between — NOT a card per result.
    /// Capped at five so the list never pushes the map off screen; the user
    /// refines the query rather than scrolling a long result set.
    private var searchResultsList: some View {
        VStack(spacing: 0) {
            ForEach(Array(viewModel.searchResults.prefix(5).enumerated()), id: \.element.id) { index, result in
                Button {
                    viewModel.selectSearchResult(result)
                    HapticFeedback.impact(.light)
                } label: {
                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        Text(result.name)
                            .font(AppFonts.subheadline)
                            .foregroundStyle(AppColors.textPrimary)
                            .lineLimit(1)
                        if result.subtitle.isEmpty == false {
                            Text(result.subtitle)
                                .font(AppFonts.footnote)
                                .foregroundStyle(AppColors.textSecondary)
                                .lineLimit(1)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, Spacing.m)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isButton)

                if index < min(viewModel.searchResults.count, 5) - 1 {
                    Divider().overlay(AppColors.border)
                }
            }
        }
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
                        .accessibilityLabel(SpokenWind.expand(preset.thresholds))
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
                .fixedSize(horizontal: false, vertical: true)

            // The caption is dropped at accessibility sizes.
            //
            // At AX5 the header alone consumed the whole screen and pushed the
            // MAP — step 1's entire interaction — off the bottom. The screen
            // said "Tap the map to drop a pin" with no map in sight, which is a
            // functional failure, not a cosmetic one. The AX5 capture showed it.
            //
            // The headline already asks the question ("Where do you fish?"),
            // and the map is self-evident once visible, so the caption is the
            // redundant line and therefore the one to drop. Same call as the
            // widget's row count: when everything cannot fit, the ESSENTIAL
            // thing stays.
            if dynamicTypeSize.isAccessibilitySize == false {
                Text(caption)
                    .font(AppFonts.body)
                    .foregroundStyle(AppColors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button(String(localized: "common.cancel.button")) {
                if viewModel.isDirty { showsDiscardDialog = true } else { dismiss() }
            }
            .tint(AppColors.glass)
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
        .padding(.vertical, Spacing.s)
        // An OPAQUE bar. `safeAreaInset` insets the scroll content beneath this
        // view, but without a background the scrolled text shows straight
        // through the button — at AX5 the "Location is off…" note rendered
        // superimposed on "Next" and neither was readable. Step 1 only became
        // scrollable in this task, so nothing had ever scrolled under it before.
        .background(AppColors.background)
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

/// Mirrors the flow's state into `@SceneStorage` so AC10 can restore it.
///
/// Extracted into a `ViewModifier` for a concrete reason, not for tidiness: with
/// the four `.onChange` modifiers inline, `AddSpotView.body` exceeded the Swift
/// type checker's budget outright ("unable to type-check this expression in
/// reasonable time"). Splitting it is the fix the compiler asks for.
private struct ScenePersistence: ViewModifier {
    let viewModel: AddSpotViewModel
    @Binding var step: Int
    @Binding var name: String
    @Binding var latitude: Double
    @Binding var longitude: Double
    @Binding var stationId: String

    func body(content: Content) -> some View {
        content
            .onChange(of: viewModel.step) { _, new in step = new.rawValue }
            .onChange(of: viewModel.name) { _, new in name = new }
            .onChange(of: viewModel.coordinate) { _, new in
                latitude = new?.latitude ?? .nan
                longitude = new?.longitude ?? .nan
            }
            .onChange(of: viewModel.selectedStationId) { _, new in
                stationId = new ?? ""
            }
    }
}
