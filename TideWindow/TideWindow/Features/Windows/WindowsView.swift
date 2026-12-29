//
//  WindowsView.swift
//  TideWindow
//
//  The North Star surface — E02-F02. Composition is Windows/A from Phase 3.5:
//  an unbroken ledger, not a stack of containers, with score encoded as length
//  on a shared horizontal track. That was decided against rendered pixels; see
//  `.claude/context/design-vocabulary.md` for what it beat and why.
//
//  §16.5: this screen ships no `.alert`. A forecast outage is a banner above a
//  list that still works, because an alert interrupts the decision the user
//  opened the app to make.
//

import SwiftUI

struct WindowsView: View {
    @Environment(AppDependencies.self) private var deps
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let onSelect: (RankedWindow) -> Void
    let onLoosenRule: (UUID) -> Void
    let onAddSpot: () -> Void

    @State private var viewModel: WindowsViewModel?
    @State private var appeared = false

    /// AC10 INTERRUPTED_FLOW: restored after a 4-hour background so the list
    /// comes back where the user left it rather than at the top. The id of the
    /// row at the top edge, nil while the list is at its start.
    @SceneStorage("windows.topRow") private var topRow: String?

    /// No `NavigationStack` of its own. RootView already owns one for the tab,
    /// and nesting a second would give this screen a private path that the
    /// router — and therefore every deep link in §17.3 — cannot push onto.
    var body: some View {
        content
            // Above the list and above an empty screen: the rule that voided
            // the armed window may well have left nothing else either.
            .safeAreaInset(edge: .top, spacing: 0) {
                if viewModel?.armedWindowWasVoided == true { voidedNotice }
            }
            // The frame BEFORE the background, and both before the title: with
            // the background applied to content alone it painted only behind the
            // empty state, leaving a grey band floating in a white screen. Not a
            // token error — every colour was correct — which is why the render
            // caught it and FW-11 did not.
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(AppColors.background)
            .navigationTitle(String(localized: "windows.title"))
            .refreshable { await viewModel?.refresh(manual: true) }
            .task { await start() }
            // TASK_5.2: arming, disarming, adding a spot and saving a rule all
            // change what this list should show, and none of them reached it —
            // the list only reloaded on a manual pull.
            .onChange(of: deps.data.windowsRevision) { _, _ in
                Task { await viewModel?.refresh(manual: false) }
            }
    }

    // MARK: - Content

    @ViewBuilder
    private var content: some View {
        switch viewModel?.state ?? .idle {
        case .idle, .loading:
            // H-07: never a ProgressView for content. The skeleton carries the
            // SHAPE of the ledger — name line, track, rationale — so the layout
            // does not jump when data lands.
            ledgerSkeleton
        case .loaded(let ranked):
            ledger(ranked)
        case .empty:
            VStack(spacing: 0) {
                emptyState
                Spacer(minLength: 0)
            }
            .padding(.top, AppTheme.sectionGap)
        case .error(.networkUnavailable):
            // §14.6. The error's own copy says "showing your last saved
            // windows", and here there are none.
            ErrorStateView(
                symbol: "wifi.slash",
                headline: String(localized: "windows.offline_empty.headline"),
                retryTitle: String(localized: "common.retry.button")
            ) {
                Task { await viewModel?.refresh(manual: true) }
            }
        case .error(let error):
            ErrorStateView(
                headline: error.errorDescription ?? String(localized: "windows.error.headline"),
                message: nil,
                retryTitle: String(localized: "common.retry.button")
            ) {
                Task { await viewModel?.refresh(manual: true) }
            }
        }
    }

    /// Five rows, because five is what fits above the fold at 393pt — the
    /// measurement the vocabulary's density rule was taken from. A skeleton that
    /// shows a different number of rows than the real list reflows on arrival.
    private var ledgerSkeleton: some View {
        VStack(alignment: .leading, spacing: AppTheme.sectionGap) {
            ForEach(0..<5, id: \.self) { _ in
                VStack(alignment: .leading, spacing: Spacing.s) {
                    TideSkeletonView().frame(height: AppFontMetrics.headlineHeight)
                    TideSkeletonView().frame(height: AppTheme.scoreTrackHeight)
                    TideSkeletonView().frame(height: AppFontMetrics.footnoteHeight)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Spacing.l)
        .padding(.top, Spacing.l)
    }

    // MARK: - The ledger

    private func ledger(_ ranked: [RankedWindow]) -> some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0, pinnedViews: []) {
                if let message = viewModel?.tideBanner?.errorDescription {
                    banner(symbol: "water.waves.slash", message: message)
                }
                if viewModel?.forecastBanner != nil {
                    banner(symbol: "wind", message: String(localized: "windows.forecast_banner"))
                }
                rows(ranked)
                attribution
            }
            .scrollTargetLayout()
            .padding(.horizontal, Spacing.l)
        }
        .scrollPosition(id: topRowBinding(ranked), anchor: .top)
        // Here and not after `load()`, which goes on refreshing behind the list.
        .onAppear { appeared = true }
    }

    /// AC10: anchored to a row, not to an index that a re-sort has since moved.
    ///
    /// The first row is stored as nil. Holding on to it by id would keep it at
    /// the top edge after a refresh ranked something better above it, and hide
    /// the best window from a user who never scrolled.
    private func topRowBinding(_ ranked: [RankedWindow]) -> Binding<String?> {
        Binding(
            get: { topRow },
            set: { topRow = $0 == ranked.first?.id.uuidString ? nil : $0 }
        )
    }

    /// Rows are separated by rhythm; only a DAY BOUNDARY earns a rule. The sort
    /// stays global — the day header groups visually without regrouping the
    /// ranking (R-2.3.1).
    private func rows(_ ranked: [RankedWindow]) -> some View {
        ForEach(Array(ranked.enumerated()), id: \.element.id.uuidString) { index, item in
            VStack(alignment: .leading, spacing: 0) {
                if Self.startsNewDay(at: index, in: ranked) {
                    dayHeader(item)
                }
                WindowRow(ranked: item, isFirst: index == 0)
                    .onTapGesture {
                        HapticFeedback.impact(.light)
                        onSelect(item)
                    }
                    .accessibilityAddTraits(.isButton)
            }
            .opacity(appeared ? 1 : 0)
            .animation(
                AppMotion.respecting(AppMotion.listItemAppear, reduceMotion: reduceMotion)
                    // H-05: the stagger caps, so a 400-window list does not take
                    // twelve seconds to finish appearing.
                    .delay(index < AppMotion.staggerCap
                           ? Double(index) * AppMotion.staggerInterval : 0),
                value: appeared
            )
        }
    }

    private func dayHeader(_ item: RankedWindow) -> some View {
        var formatter = Date.FormatStyle.dateTime.weekday(.wide).day().month(.wide)
        formatter.timeZone = item.timeZone
        return Text(item.window.startAt.formatted(formatter))
        .font(AppFonts.subheadline)
        .foregroundStyle(AppColors.textSecondary)
        .padding(.top, AppTheme.sectionGap)
        .padding(.bottom, Spacing.s)
        .accessibilityAddTraits(.isHeader)
    }

    // MARK: - Banner, empty, attribution

    /// AC6: a `colorWarning` outline above a working list. `errorShake` and the
    /// `.error` haptic fire once, on arrival — not on every re-render, which
    /// would buzz the phone through a whole refresh cycle.
    private func banner(symbol: String, message: String) -> some View {
        banner(symbol: symbol, message: message, action: String(localized: "common.retry.button")) {
            Task { await viewModel?.refresh(manual: true) }
        }
    }

    /// ERR-DAT-001, in the catalogue's own words.
    private var voidedNotice: some View {
        banner(
            symbol: "bell.slash",
            message: AppError.dataInvalidated(reason: "").errorDescription ?? "",
            action: String(localized: "common.dismiss.button")
        ) {
            viewModel?.dismissVoidedNotice()
        }
        .padding(.horizontal, Spacing.l)
        .padding(.bottom, Spacing.s)
        .background(AppColors.background)
    }

    private func banner(
        symbol: String, message: String, action: String, perform: @escaping () -> Void
    ) -> some View {
        HStack(alignment: .top, spacing: Spacing.s) {
            Image(systemName: symbol)
                .foregroundStyle(AppColors.warning)
                .accessibilityHidden(true)
            Text(message)
                .font(AppFonts.footnote)
                .foregroundStyle(AppColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Button(action, action: perform)
                .font(AppFonts.footnote)
                .foregroundStyle(AppColors.primary)
                .frame(minWidth: AppTheme.minimumTapTarget, minHeight: AppTheme.minimumTapTarget)
        }
        .padding(Spacing.m)
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Radius.card)
                .stroke(AppColors.warning, lineWidth: AppTheme.hairline)
        )
        .padding(.top, Spacing.m)
        .accessibilityElement(children: .combine)
    }

    /// AC1. Two different empties: "you have no spots" and "your spots produced
    /// nothing" are different problems with different fixes, and one message for
    /// both would send a new user to loosen a rule they never wrote.
    /// Top-aligned, per the vocabulary's Empty & sparse rule: "sparse content
    /// stays top-aligned and does not float to vertical centre". The shared
    /// `EmptyStateView` centres itself in whatever it is given, so the alignment
    /// is imposed here rather than by changing a component four other screens
    /// depend on.
    @ViewBuilder
    private var emptyState: some View {
        if let spotId = viewModel?.nearestMissSpotId {
            EmptyStateView(
                symbol: "slider.horizontal.3",
                headline: String(localized: "windows.empty.headline"),
                message: String(localized: "windows.empty.body"),
                ctaTitle: String(localized: "windows.empty.cta")
            ) {
                onLoosenRule(spotId)
            }
        } else {
            EmptyStateView(
                symbol: "mappin.and.ellipse",
                headline: String(localized: "windows.no_spots.headline"),
                message: String(localized: "windows.no_spots.body"),
                ctaTitle: String(localized: "windows.no_spots.cta"),
                ctaAction: onAddSpot
            )
        }
    }

    /// R-4.2.1. Attribution is a licence obligation for both sources, so it
    /// lives in the list itself rather than only behind a Settings tap.
    private var attribution: some View {
        Text(String(localized: "windows.attribution"))
            .font(AppFonts.caption)
            .foregroundStyle(AppColors.textSecondary)
            .padding(.vertical, AppTheme.sectionGap)
    }

    // MARK: - Lifecycle

    private func start() async {
        if viewModel == nil {
            viewModel = deps.makeWindowsViewModel()
        }
        await viewModel?.load()
    }

    /// True when this row opens a new calendar day — evaluated in EACH row's own
    /// station zone, because two spots in different zones can legitimately
    /// disagree about which day a given instant falls on.
    static func startsNewDay(at index: Int, in ranked: [RankedWindow]) -> Bool {
        guard index > 0 else { return true }
        let current = ranked[index]
        let previous = ranked[index - 1]

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = current.timeZone
        var previousCalendar = Calendar(identifier: .gregorian)
        previousCalendar.timeZone = previous.timeZone

        let currentDay = calendar.dateComponents([.year, .month, .day], from: current.window.startAt)
        let previousDay = previousCalendar.dateComponents(
            [.year, .month, .day], from: previous.window.startAt
        )
        return currentDay != previousDay
    }
}
