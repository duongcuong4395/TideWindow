//
//  SpotsView.swift
//  TideWindow
//
//  E01-F01 AC1 — Tab 2 root (§12.2).
//
//  AC1 specifies this screen's empty state exactly: SF Symbol
//  `mappin.and.ellipse` at 44pt in `colorTextSecondary`, headline "No spots
//  yet", body "Add the water you actually fish. TideWindow scores it against
//  your rules.", one `PrimaryButtonStyle` CTA "Add a Spot", entering with
//  `AppMotion.screenEnter` and NO haptic.
//
//  It is the first screen a new user sees with intent, and the copy is the
//  product's whole pitch in two sentences.
//

import SwiftUI

struct SpotsView: View {
    @Environment(AppDependencies.self) private var deps
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let onSelect: (Spot) -> Void
    let onAddSpot: () -> Void
    let onPaywall: () -> Void

    @State private var viewModel: SpotsViewModel?
    @State private var appeared = false

    var body: some View {
        content
            // Below the empty screen too: the spot archived may be the only one.
            .safeAreaInset(edge: .bottom, spacing: 0) { undoToast }
            .animation(
                AppMotion.respecting(AppMotion.screenEnter, reduceMotion: reduceMotion),
                value: viewModel?.undoable
            )
            .seaChrome()
            .navigationTitle(Text("spots.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        HapticFeedback.impact(.light)
                        // R-4.1.1 enforced BEFORE the flow, not at save. A user
                        // who completes three steps and is then told "no" has
                        // been made to do work for nothing.
                        if viewModel?.isAtFreeCap == true { onPaywall() } else { onAddSpot() }
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel(Text("spots.add.label"))
                }
            }
            .refreshable { await viewModel?.load(forceRefresh: true) }
            .task { await start() }
            // TASK_5.2: re-ask the repository when spots change anywhere —
            // Add Spot's sheet, an archive from another screen. The store holds
            // a REVISION, never a second copy of the spots.
            .onChange(of: deps.data.spotsRevision) { _, _ in
                Task { await viewModel?.load(forceRefresh: true) }
            }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel?.state ?? .idle {
        case .idle, .loading:
            skeleton
        case .loaded(let spots):
            list(spots)
        case .empty:
            // AC1, verbatim.
            EmptyStateView(
                symbol: "mappin.and.ellipse",
                headline: String(localized: "spots.empty.headline"),
                message: String(localized: "spots.empty.body"),
                ctaTitle: String(localized: "spots.empty.cta"),
                ctaAction: onAddSpot
            )
        case .error(let error):
            ErrorStateView(
                headline: error.errorDescription ?? String(localized: "windows.error.headline"),
                message: nil,
                retryTitle: String(localized: "common.retry.button")
            ) {
                Task { await viewModel?.retry() }
            }
        }
    }

    @ViewBuilder
    private var undoToast: some View {
        if let archived = viewModel?.undoable {
            ToastView(
                message: String(
                    format: archived.wasArmed
                        ? String(localized: "spots.archived.toast_armed.format")
                        : String(localized: "spots.archived.toast.format"),
                    archived.name
                ),
                action: String(localized: "common.undo.button"),
                perform: { Task { await viewModel?.undoArchive() } },
                onExpire: { viewModel?.expireUndo(archived.id) }
            )
            .id(archived.id)
            .transition(.opacity)
        }
    }

    private var skeleton: some View {
        VStack(spacing: Spacing.m) {
            ForEach(0..<4, id: \.self) { _ in
                TideSkeletonView().frame(height: AppFontMetrics.headlineHeight * 2)
            }
            Spacer(minLength: 0)
        }
        .padding(Spacing.l)
    }

    private func list(_ spots: [Spot]) -> some View {
        List {
            Section {
                ForEach(Array(spots.enumerated()), id: \.element.id) { index, spot in
                    Button { onSelect(spot) } label: { SpotRow(spot: spot) }
                        .buttonStyle(.plain)
                        // TASK_6.0 Q5. H-05 caps the stagger at
                        // `AppMotion.staggerCap`: past that, items appear
                        // instantly rather than making a long list feel slow.
                        .opacity(appeared ? 1 : 0)
                        .animation(
                            AppMotion.respecting(
                                AppMotion.listItemAppear, reduceMotion: reduceMotion
                            )
                            .delay(index < AppMotion.staggerCap
                                   ? Double(index) * AppMotion.staggerInterval : 0),
                            value: appeared
                        )
                        .swipeActions(edge: .trailing) {
                            // R-4.1.3: ARCHIVE, not delete. The destructive
                            // role is right — it removes the spot from the
                            // list — but nothing is destroyed, and the copy
                            // says so.
                            Button(String(localized: "spots.archive")) {
                                Task { await viewModel?.archive(spot) }
                            }
                            .tint(AppColors.warning)
                        }
                }
            }
            .listRowBackground(AppColors.surface)

            // R-4.1.3 made visible. A downgraded user must be able to SEE that
            // their spots still exist, or "archived, never deleted" is a claim
            // they have no way to check.
            if let archived = viewModel?.archived, archived.isEmpty == false {
                Section {
                    ForEach(archived) { spot in
                        SpotRow(spot: spot)
                            .foregroundStyle(AppColors.textSecondary)
                    }
                } header: {
                    Text("spots.archived.header")
                        .foregroundStyle(AppColors.primary)
                } footer: {
                    Text("spots.archived.footer")
                        .foregroundStyle(AppColors.textSecondary)
                }
                .listRowBackground(AppColors.surface)
            }
        }
        .listStyle(.insetGrouped)
        .onWater()
        .onAppear { appeared = true }
    }

    private func start() async {
        if viewModel == nil { viewModel = deps.makeSpotsViewModel() }
        await viewModel?.load()
    }
}

struct SpotRow: View {
    let spot: Spot

    var body: some View {
        HStack(spacing: Spacing.m) {
            Image(systemName: "water.waves")
                .font(.body.weight(AppFonts.symbolWeight))
                .foregroundStyle(AppColors.primary)
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
                .frame(width: 40, height: 40)
                .background(AppColors.shallow, in: .circle)
                .accessibilityHidden(true)
            details
        }
        .padding(.vertical, Spacing.xs)
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(spot.name)
                .font(AppFonts.headline)
                .foregroundStyle(AppColors.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            // R-1.2.2 / AP-05: a spot's station is provenance, and provenance
            // is never behind a tap. An unbound spot says so rather than
            // showing nothing, because "no station" is why it has no windows.
            Text(
                spot.stationId.map {
                    String(format: String(localized: "spots.station.format"), $0)
                } ?? String(localized: "spots.station.unbound")
            )
            .font(AppFonts.footnote.monospacedDigit())
            .foregroundStyle(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(.rect)
    }
}
