//
//  SpotDetailView.swift
//  TideWindow
//
//  E02-F03, and the host for E03-F01's Arm CTA (§15.4: "pinned below the curve").
//
//  Composition is SpotDetail/A from Phase 3.5 — chart dominant — with the two
//  defects the vocabulary recorded against it repaired:
//    · R-4: the band is clipped UNDER the curve, not a full-height column.
//      Fixed in `TideCurveCanvas`.
//    · The band and the Arm CTA rendered as "two competing amber masses". The
//      band is now water rather than a rectangle, so the two are no longer the
//      same kind of shape — verified against the render, not asserted.
//
//  Vocabulary, Composition: "Station, id and datum appear inline on any screen
//  showing a height — never only behind a tap." The header carries all three.
//

import SwiftUI

struct SpotDetailView: View {
    @Environment(AppDependencies.self) private var deps
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let spotId: UUID
    let focusWindow: UUID?
    let windowHasPassed: Bool
    let onPaywall: () -> Void
    let onEditRule: (UUID) -> Void
    let onProvenance: (String) -> Void
    let onChangeStation: (UUID) -> Void

    @State private var viewModel: SpotDetailViewModel?
    @State private var arm: ArmWindowViewModel?
    @State private var showsFactorBreakdown = false

    var body: some View {
        content
            .seaChrome(wave: showsHeader == false)
            .navigationBarTitleDisplayMode(.inline)
            .task { await start() }
            // Arming shows at once; a saved rule shows again when its scores land.
            .onChange(of: [deps.data.windowsRevision, deps.data.savedScoresRevision]) { old, new in
                Task {
                    await arm?.disarmIfInvalidated()
                    await viewModel?.refresh(spotId: spotId, rescoring: old[1] == new[1])
                }
            }
    }

    /// Loaded, the name sits in the deep water and the wave is under it.
    private var showsHeader: Bool {
        if case .loaded = viewModel?.state { return true }
        return false
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel?.state ?? .idle {
        case .idle, .loading:
            skeleton
        case .loaded(let loaded):
            scrollingBody(loaded)
        case .empty:
            EmptyStateView(
                symbol: "water.waves",
                headline: String(localized: "spot_detail.empty.headline"),
                message: String(localized: "spot_detail.empty.body")
            )
            .padding(.top, AppTheme.sectionGap)
        case .error(let error) where error.isAboutTheStation:
            // ERR-TID-001: asking the same station again is not the way out.
            ErrorStateView(
                headline: error.errorDescription ?? String(localized: "windows.error.headline"),
                message: nil,
                retryTitle: String(localized: "spot_detail.pick_station")
            ) {
                onChangeStation(spotId)
            }
        case .error(let error):
            ErrorStateView(
                headline: error.errorDescription ?? String(localized: "windows.error.headline"),
                message: nil,
                retryTitle: String(localized: "common.retry.button")
            ) {
                Task { await reload() }
            }
        }
    }

    private var skeleton: some View {
        VStack(alignment: .leading, spacing: Spacing.l) {
            TideSkeletonView().frame(height: AppFontMetrics.headlineHeight)
            TideSkeletonView().frame(height: AppTheme.curveHeight)
            TideSkeletonView().frame(height: AppFontMetrics.footnoteHeight)
            Spacer(minLength: 0)
        }
        .padding(Spacing.l)
    }

    // MARK: - Loaded

    private func loadedBody(_ loaded: SpotDetailContent) -> some View {
        VStack(alignment: .leading, spacing: Spacing.l) {
            if windowHasPassed { passedNotice }
            VStack(alignment: .leading, spacing: Spacing.l) {
                curve(loaded)
                readouts(loaded)
            }
            .padding(Spacing.m)
            .surfaceTier(.raised)
            if let notice = arm?.liveActivityNotice { liveActivityNotice(notice) }
            if isArmed(loaded) {
                if let lead = arm?.scheduledLeadMinutes { activityStartFootnote(lead) }
                if let date = arm?.activityWaitsUntil { activityWaitsFootnote(date) }
            }
            if arm?.invalidatedNotice != nil { invalidatedFootnote }
            // §15.4 says "pinned below the CURVE", and that is literal: directly
            // under the chart group, not floated to the bottom of the screen.
            //
            // Bottom-pinning it left a large empty gap that isolated the button
            // and made it read as the most saturated mass on screen — which
            // inverts the vocabulary's binding test for this screen, that the
            // Window Band must be the brightest element present. Sitting it
            // under the readouts keeps the chart group dominant and leaves the
            // lower area for the Tier 2 content (factor breakdown, access
            // points) that §15.4 reveals on scroll.
            armButton(loaded)

            // §15.4 Tier 2, revealed on scroll. Its own view model, so an
            // Overpass outage degrades THIS SECTION and nothing above it
            // (ERR-OSM-001) — the tide curve does not depend on a
            // volunteer-run third-party service.
            AccessPointSection(spot: loaded.spot)
                .padding(Spacing.l)
                .surfaceTier(.shore)
                .padding(.top, Spacing.s)

            Spacer(minLength: 0)
        }
        .padding(Spacing.l)
        .armPrompts(arm: arm, onPaywall: onPaywall)
        .sheet(isPresented: $showsFactorBreakdown) {
            FactorBreakdownView(
                window: loaded.window,
                rule: loaded.rule,
                onEditRule: {
                    showsFactorBreakdown = false
                    onEditRule(loaded.spot.id)
                }
            )
        }
    }

    /// Wrapped in a ScrollView for two reasons, both seen in renders: §15.4
    /// reveals Tier 2 content (factor breakdown, access points) on scroll, and
    /// at AX5 the un-scrolled body drove the title up under the navigation bar
    /// so the back button and the spot name overlapped.
    private func scrollingBody(_ loaded: SpotDetailContent) -> some View {
        ScrollView {
            VStack(spacing: 0) {
                header(loaded)
                loadedBody(loaded)
            }
        }
    }

    private func header(_ loaded: SpotDetailContent) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(loaded.spot.name)
                .font(AppFonts.title2)
                .foregroundStyle(AppColors.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            // R-1.2.2 / AP-05 / vocabulary Composition: station, id, datum and
            // distance INLINE. This screen shows a height, so its provenance is
            // not allowed to hide behind a tap.
            if let station = loaded.station {
                Button {
                    HapticFeedback.impact(.light)
                    onProvenance(station.id)
                } label: {
                    HStack(alignment: .firstTextBaseline, spacing: Spacing.s) {
                        Text(
                            String(
                                format: String(localized: "spot_detail.station.format"),
                                station.name, station.id, station.datum,
                                Self.distance(loaded.stationDistanceMeters)
                            )
                        )
                        .foregroundStyle(AppColors.textSecondary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                        Image(systemName: "info.circle")
                            .foregroundStyle(AppColors.primary)
                            .accessibilityHidden(true)
                    }
                    .font(AppFonts.footnote)
                    .frame(minHeight: AppTheme.minimumTapTarget)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityHint(String(localized: "spot_detail.station.hint"))
            }

            Button {
                HapticFeedback.impact(.light)
                onChangeStation(loaded.spot.id)
            } label: {
                Text("spot_detail.change_station")
                    .font(AppFonts.footnote.weight(.semibold))
                    .foregroundStyle(AppColors.primary)
                    .frame(minHeight: AppTheme.minimumTapTarget)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, Spacing.l)
        .padding(.top, Spacing.s)
        .padding(.bottom, Spacing.l)
        .frame(maxWidth: .infinity, alignment: .leading)
        // The bar's deep water carries on under the name, and stays joined to
        // it when the page is pulled down.
        .background(alignment: .bottom) {
            VStack(spacing: 0) {
                AppColors.deep
                WaveEdge()
            }
            .padding(.top, -1000)
        }
        .onDeepWater()
    }

    /// E02-F02 AC11: the user tapped a window that had already ended, so the
    /// screen says why they are looking at a different one.
    private var passedNotice: some View {
        Text(String(localized: "spot_detail.window_passed"))
            .font(AppFonts.footnote)
            .foregroundStyle(AppColors.warning)
    }

    private func curve(_ loaded: SpotDetailContent) -> some View {
        // GeometryReader, NOT `UIScreen.main.bounds` — that is on the forbidden
        // list, and rightly: it is the whole screen, not this view, so it is
        // wrong under Split View, wrong on iPad, and wrong the moment the
        // margins change. The scrub fraction must be taken against the width the
        // CANVAS actually got.
        GeometryReader { proxy in
            TideCurveCanvas(
                curve: loaded.curve,
                window: loaded.window,
                bracketing: loaded.bracketing,
                timeZoneIdentifier: loaded.station?.timeZoneIdentifier,
                readoutAt: viewModel?.readoutTime(in: loaded) ?? loaded.window.startAt,
                spokenReadout: readout(in: loaded).map { readout in
                    [heightReadout(readout, loaded), windReadout(readout, loaded)]
                        .compactMap { $0?.accessibilityDescription }.joined(separator: ". ")
                } ?? "",
                onStep: { viewModel?.step($0, in: loaded) }
            )
            .contentShape(.rect)
            // §12: direct manipulation, no handle. Dragging anywhere on the
            // chart scrubs, which is why the canvas draws a rule and not a knob.
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        scrub(to: value.location.x, width: proxy.size.width, in: loaded)
                    }
                    .onEnded { _ in HapticFeedback.selection() }
            )
        }
        .frame(height: AppTheme.curveHeight)
    }

    // AP-05, now through the component the direction has required since Phase
    // 2.5 rather than by hand: value, unit, datum and prediction time bound into
    // ONE accessibility element, so VoiceOver reads "1.2 metres above MLLW,
    // predicted, at 09:42" instead of landing on a bare "1.2".
    private func heightReadout(
        _ readout: SpotDetailViewModel.Readout, _ loaded: SpotDetailContent
    ) -> MeasurementText {
        MeasurementText(
            value: String(format: "%.1f", readout.heightMeters),
            unit: "m",
            datum: loaded.station?.datum,
            predictedFor: readout.time,
            timeZoneIdentifier: loaded.station?.timeZoneIdentifier,
            emphasis: .prominent
        )
    }

    // No datum: a gust in knots has no vertical reference, and inventing one
    // would be worse than omitting it. The compass direction rides with the unit
    // because they are one fact.
    private func windReadout(
        _ readout: SpotDetailViewModel.Readout, _ loaded: SpotDetailContent
    ) -> MeasurementText? {
        readout.gustKnots.map { gust in
            MeasurementText(
                value: "\(gust)",
                unit: "kt",
                from: readout.windFromCompass,
                predictedFor: readout.time,
                timeZoneIdentifier: loaded.station?.timeZoneIdentifier,
                showsTime: false,
                emphasis: .prominent
            )
        }
    }

    private func readout(in loaded: SpotDetailContent) -> SpotDetailViewModel.Readout? {
        viewModel.map { $0.readout(at: $0.readoutTime(in: loaded), content: loaded) }
    }

    private func readouts(_ loaded: SpotDetailContent) -> some View {
        let readout = readout(in: loaded)
        // Side by side at normal sizes; stacked at accessibility sizes.
        //
        // At AX5 the three-column HStack truncated the VALUES — "… m…" and
        // "… sc…" — deleting the height and the score, which are the two
        // numbers this screen exists to show. Third screen this session where
        // AX5 needed an H→V switch; see known-issues.
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.m))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Spacing.xl))

        return layout {
            if let readout {
                readoutCell("water.waves") { heightReadout(readout, loaded) }
                if let wind = windReadout(readout, loaded) {
                    readoutCell("wind") { wind }
                }
            }
            // §5.6: "No score is ever shown without that breakdown one tap
            // away." The score readout IS the affordance — a separate "why?"
            // link would make the breakdown feel like an appendix rather than
            // part of the number.
            Button {
                HapticFeedback.impact(.light)
                showsFactorBreakdown = true
            } label: {
                readoutCell("gauge.with.needle") {
                    readoutColumn(
                        value: "\(loaded.window.score)",
                        unit: String(localized: "spot_detail.label.score"),
                        caption: loaded.window.verdict.localizedDescription
                    )
                }
            }
            .buttonStyle(.plain)
            .frame(minHeight: AppTheme.minimumTapTarget)
            .accessibilityHint(String(localized: "spot_detail.score.hint"))
        }
    }

    private func readoutCell(
        _ symbol: String, @ViewBuilder value: () -> some View
    ) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Image(systemName: symbol)
                .font(AppFonts.footnote.weight(AppFonts.symbolWeight))
                .foregroundStyle(AppColors.primary)
                .accessibilityHidden(true)
            value()
        }
    }

    /// NOT a `MeasurementText`. A score is derived, dimensionless, and has no
    /// datum — wrapping it here would attach a provenance it does not have, and
    /// §5.6 already puts its justification one tap away in the breakdown.
    ///
    /// The score is a readout among readouts, deliberately. Rejection R-3:
    /// "score numeral as the dominant element on Spot Detail — it demotes the
    /// Window Band." It gets the same type scale as the height and the gust.
    private func readoutColumn(value: String, unit: String, caption: String?) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.xs) {
                Text(value)
                    .font(AppFonts.numericTitle2)
                    .foregroundStyle(AppColors.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(unit)
                    .font(AppFonts.footnote)
                    .foregroundStyle(AppColors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .fixedSize(horizontal: false, vertical: true)
            if let caption {
                Text(caption)
                    .font(AppFonts.footnote)
                    .foregroundStyle(AppColors.textSecondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// AC6: informational, with "Open Settings". No `errorShake`, no error
    /// haptic — the user did not cause this and the arm did not fail.
    private func liveActivityNotice(_ error: AppError) -> some View {
        HStack(alignment: .top, spacing: Spacing.s) {
            Image(systemName: "info.circle")
                .foregroundStyle(AppColors.textSecondary)
                .accessibilityHidden(true)
            Text(String(localized: "arm.live_activity_unavailable"))
                .font(AppFonts.footnote)
                .foregroundStyle(AppColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if let url = URL(string: UIApplication.openSettingsURLString) {
                Link(String(localized: "arm.open_settings"), destination: url)
                    .font(AppFonts.footnote)
                    .frame(minHeight: AppTheme.minimumTapTarget)
            }
        }
    }

    /// AC3: "the app shows a `.footnote` 'Live Activity starts 5 hours before
    /// the window'". FIVE — the actual lead after R-3.1.1's eight-hour cap, not
    /// the three the user configured. Telling them the setting would be telling
    /// them they have less warning than they do.
    private func activityStartFootnote(_ leadMinutes: Int) -> some View {
        Text(
            String(
                format: String(localized: "spot_detail.activity_start.format"),
                Duration.seconds(leadMinutes * 60)
                    .formatted(.units(allowed: [.hours, .minutes], width: .wide))
            )
        )
        .font(AppFonts.footnote)
        .foregroundStyle(AppColors.textSecondary)
        .fixedSize(horizontal: false, vertical: true)
    }

    /// Before iOS 26, too early for one. An empty Lock Screen after arming would
    /// otherwise look like a failure.
    private func activityWaitsFootnote(_ date: Date) -> some View {
        Text(
            String(
                format: String(localized: "spot_detail.activity_waits.format"),
                date.formatted(.dateTime.weekday().day().month(.abbreviated).hour().minute())
            )
        )
        .font(AppFonts.footnote)
        .foregroundStyle(AppColors.textSecondary)
        .fixedSize(horizontal: false, vertical: true)
    }

    /// AC9. Not an `errorShake` and not a `.error` haptic: the user did not
    /// cause this, and their rule edit succeeded. It is a consequence they are
    /// entitled to know about, not a failure.
    private var invalidatedFootnote: some View {
        Text(String(localized: "arm.invalidated"))
            .font(AppFonts.footnote)
            .foregroundStyle(AppColors.warning)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func armButton(_ loaded: SpotDetailContent) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            // TASK_6.4: an ARMED window used to show "Arm Window" again, and
            // `ArmWindowViewModel.disarm()` — implemented and tested since
            // F-004 — had no caller anywhere in the app. A user could commit to
            // a window and had no way to take it back except letting it expire.
            //
            // Found by the string audit: `spot_detail.disarm` was an orphaned
            // key, which is what an unbuilt affordance looks like from the
            // catalogue's side.
            Button(isArmed(loaded) ? String(localized: "spot_detail.disarm")
                                   : String(localized: "spot_detail.arm")) {
                HapticFeedback.impact(.medium)
                Task {
                    if isArmed(loaded) {
                        await arm?.disarm(loaded.window)
                    } else {
                        await arm?.arm(windowId: loaded.window.id)
                    }
                }
            }
            // DV-04: filled, but in `colorPrimary` rather than `colorAccent`.
            // The accent on THIS screen belongs to the Window Band — see the
            // vocabulary's binding test and its recorded rejection of two
            // competing amber masses. Raising the band's opacity to out-weigh
            // an accent CTA only made the two match exactly, which the render
            // showed plainly; the hue is the lever, not the opacity.
            .buttonStyle(PrimaryButtonStyle(fill: .primary, reduceMotion: reduceMotion))
            .disabled(arm?.isArming == true)

            // §5.6: a one-time caption the first time a GO appears. It explains
            // what arming DOES, because there is no prior model for it. Once
            // armed, the explanation is spent — the countdown IS the model.
            Text(armCaption(loaded))
                .font(AppFonts.footnote)
                .foregroundStyle(AppColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func armCaption(_ loaded: SpotDetailContent) -> String {
        guard isArmed(loaded) else { return String(localized: "spot_detail.arm.first_time") }
        // The countdown can be days away, switched off or swiped away.
        return arm?.isCountdownShowing == true
            ? String(localized: "spot_detail.armed") : String(localized: "spot_detail.armed.no_countdown")
    }

    /// The window's own persisted status, not the view model's in-memory copy:
    /// Spot Detail can be reached fresh from a widget deep link, where the arm
    /// view model has not yet loaded anything.
    private func isArmed(_ loaded: SpotDetailContent) -> Bool {
        loaded.window.status == .armed || loaded.window.status == .running
    }

    // MARK: - Behaviour

    private func scrub(to x: CGFloat, width: CGFloat, in loaded: SpotDetailContent) {
        guard let viewModel,
              let first = loaded.curve.first?.time,
              let last = loaded.curve.last?.time
        else { return }

        let fraction = max(0, min(1, x / max(width, 1)))
        let span = last.timeIntervalSince(first)
        viewModel.scrubbedAt = viewModel.clampedScrub(
            first.addingTimeInterval(span * Double(fraction)), content: loaded
        )
    }

    private func start() async {
        if viewModel == nil { viewModel = deps.makeSpotDetailViewModel() }
        if arm == nil { arm = deps.makeArmWindowViewModel() }
        viewModel?.linkedWindowHasPassed = windowHasPassed
        await viewModel?.load(spotId: spotId, focusWindow: focusWindow)
        await arm?.reconcileOnLaunch()
    }

    private func reload() async {
        viewModel = deps.makeSpotDetailViewModel()
        await viewModel?.load(spotId: spotId, focusWindow: focusWindow)
    }

    // MARK: - Formatting

    static func distance(_ meters: Double?) -> String {
        guard let meters else { return "" }
        return Measurement(value: meters, unit: UnitLength.meters)
            .converted(to: .kilometers)
            .formatted(.measurement(width: .abbreviated, usage: .road))
    }

    static func time(_ date: Date?, zone: String?) -> String? {
        guard let date else { return nil }
        var formatter = Date.FormatStyle.dateTime.hour().minute()
        if let zone, let timeZone = TimeZone(identifier: zone) {
            formatter.timeZone = timeZone
        }
        return date.formatted(formatter)
    }
}

private extension AppError {
    var isAboutTheStation: Bool {
        if case .predictionsUnavailable = self { return true }
        return false
    }
}
