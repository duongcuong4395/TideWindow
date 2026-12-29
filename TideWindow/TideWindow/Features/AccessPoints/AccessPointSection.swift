//
//  AccessPointSection.swift
//  TideWindow
//
//  E01-F02 AC1 · AC2 · AC3 · AC4 · AC5. §15.4 Tier 2 on Spot Detail.
//
//  R-4.2.1 / AC5: the ODbL attribution renders in EVERY state — loaded, empty
//  and error. It sits outside the state switch for exactly that reason; putting
//  it inside the `.loaded` branch is how attribution goes missing on the two
//  screens nobody screenshots.
//

import SwiftUI

struct AccessPointSection: View {
    let spot: Spot

    @Environment(AppDependencies.self) private var deps
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var viewModel: AccessPointsViewModel?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            Text(String(localized: "access.title"))
                .font(AppFonts.headline)
                .foregroundStyle(AppColors.textPrimary)

            content

            // AC5. OUTSIDE the switch: present in the loaded, empty AND error
            // states, because ODbL attaches to the data's presence on screen,
            // not to a successful fetch.
            Text(OverpassRequest.attribution)
                .font(AppFonts.caption2)
                .foregroundStyle(AppColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .task { await start() }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel?.state ?? .idle {
        case .idle, .loading:
            VStack(alignment: .leading, spacing: Spacing.s) {
                ForEach(0..<3, id: \.self) { _ in
                    TideSkeletonView().frame(height: AppFontMetrics.footnoteHeight)
                }
            }
        case .loaded(let points):
            VStack(alignment: .leading, spacing: Spacing.s) {
                ForEach(points) { point in row(point) }
                if viewModel?.wasCapped == true {
                    Text(String(localized: "access.capped"))
                        .font(AppFonts.footnote)
                        .foregroundStyle(AppColors.textSecondary)
                }
                if let fetchedAt = points.first?.fetchedAt {
                    // AC2: cached points render WITH their fetch date, so an
                    // offline user can judge how old the answer is rather than
                    // being told only that it is cached.
                    Text(
                        String(
                            format: String(localized: "access.fetched.format"),
                            fetchedAt.formatted(date: .abbreviated, time: .shortened)
                        )
                    )
                    .font(AppFonts.caption)
                    .foregroundStyle(AppColors.textSecondary)
                }
            }
        case .empty:
            // AC1's exact copy and symbol.
            EmptyStateView(
                symbol: "parkingsign",
                headline: String(localized: "access.empty.headline"),
                message: String(localized: "access.empty.body")
            )
        case .error:
            // AC3: inline, with Retry. The rest of Spot Detail is untouched —
            // this section is the only thing that degrades (ERR-OSM-001).
            ErrorStateView(
                headline: String(localized: "access.error.headline"),
                message: nil,
                retryTitle: String(localized: "common.retry.button")
            ) {
                Task { await viewModel?.retry(for: spot) }
            }
        }
    }

    private func row(_ point: AccessPoint) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.xs))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Spacing.s))

        return layout {
            Image(systemName: point.kind.symbolName)
                .foregroundStyle(AppColors.primary)
                .frame(minWidth: Spacing.xl)
                .accessibilityHidden(true)

            // An unnamed OSM element falls back to its KIND, not to an invented
            // name — "Parking" is what we know, and claiming more would make an
            // untagged car park look surveyed.
            Text(point.name ?? point.kind.localizedDescription)
                .font(AppFonts.body)
                .foregroundStyle(AppColors.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            if dynamicTypeSize.isAccessibilitySize == false { Spacer(minLength: Spacing.s) }

            Text(
                String(
                    format: String(localized: "access.distance.format"),
                    Measurement(value: point.distanceMeters, unit: UnitLength.meters)
                        .formatted(.measurement(width: .abbreviated, usage: .road))
                )
            )
            .font(AppFonts.numeric(Font.footnote))
            .foregroundStyle(AppColors.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(minHeight: AppTheme.minimumTapTarget)
        .accessibilityElement(children: .combine)
    }

    private func start() async {
        if viewModel == nil {
            viewModel = AccessPointsViewModel(repository: deps.accessPoints, clock: deps.clock)
        }
        await viewModel?.load(for: spot)
    }
}
