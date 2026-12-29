//
//  PaywallView.swift
//  TideWindow
//
//  E04-F02 AC1–AC6.
//
//  UI Spec: "[CTA] / PrimaryButtonStyle / colorAccent fill, the only accent
//  element on screen". That constraint is doing real work — a paywall is where
//  the temptation to shout is strongest, and DV-02 already reserves the accent
//  for the one thing that matters.
//

import SwiftUI

struct PaywallView: View {
    @Environment(AppDependencies.self) private var deps
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let context: PaywallContext

    @State private var viewModel: PaywallViewModel?

    var body: some View {
        NavigationStack {
            content
                .navigationTitle(Text("paywall.title"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(String(localized: "paywall.close")) { dismiss() }
                    }
                }
        }
        .task { await start() }
        .onChange(of: viewModel?.didPurchase ?? false) { _, purchased in
            if purchased {
                HapticFeedback.notification(.success)
                dismiss()
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel?.state ?? .idle {
        case .idle, .loading:
            skeleton
        case .loaded(let plans):
            loaded(plans)
        case .empty:
            offline
        case .error:
            // AC2: StoreKit unreachable renders THIS, never a blank list.
            offline
        }
    }

    private var skeleton: some View {
        VStack(alignment: .leading, spacing: Spacing.l) {
            TideSkeletonView().frame(height: AppFontMetrics.headlineHeight * 2)
            TideSkeletonView().frame(height: AppFontMetrics.bodyHeight * 4)
            Spacer(minLength: 0)
            TideSkeletonView().frame(height: 50)
        }
        .padding(Spacing.l)
    }

    /// AC2.
    private var offline: some View {
        ErrorStateView(
            headline: String(localized: "paywall.offline.headline"),
            message: String(localized: "paywall.offline.body"),
            retryTitle: String(localized: "common.retry.button")
        ) {
            Task { await viewModel?.retry() }
        }
        .safeAreaInset(edge: .bottom) {
            // AC3: Restore must be present even when the catalogue failed to
            // load. A subscriber reinstalling on a flaky connection is exactly
            // the person who needs it, and hiding it behind a successful
            // product fetch is hiding it when it matters most.
            VStack(spacing: Spacing.s) {
                purchaseMessage
                restoreButton
            }
            .padding(Spacing.l)
        }
    }

    /// AC5 says price, period, terms and both legal links must be visible
    /// WITHOUT scrolling — App Store Guideline 3.1.2, a rejection risk.
    ///
    /// At AX5 that is physically impossible for the whole screen: the first
    /// version was a plain `VStack`, and the capture showed the feature list
    /// overlapping the navigation bar with the CTA, the terms and both links
    /// entirely off-screen and unreachable.
    ///
    /// So the screen is split by what the guideline actually protects. The
    /// commercial block — terms, links, CTA, restore — is PINNED and always on
    /// screen at every type size. The marketing above it scrolls. That
    /// satisfies AC5 more completely than the layout that nominally fit at
    /// default size and failed entirely at AX5.
    private func loaded(_ plans: [SubscriptionPlan]) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                // AC1 — always first, always naming the trigger.
                Text(verbatim: viewModel?.headline ?? "")
                    .font(AppFonts.title2)
                    .foregroundStyle(AppColors.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                features
                planPicker(plans)
            }
            .padding(Spacing.l)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.s) {
                terms
                purchaseMessage
                cta
                restoreButton
            }
            .padding(Spacing.l)
            .background(.bar)
        }
    }

    private var features: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            ForEach(Self.featureKeys, id: \.self) { key in
                HStack(alignment: .firstTextBaseline, spacing: Spacing.s) {
                    Image(systemName: "checkmark")
                        .font(AppFonts.footnote)
                        .foregroundStyle(AppColors.textSecondary)
                        .accessibilityHidden(true)
                    Text(LocalizedStringKey(key))
                        .font(AppFonts.body)
                        .foregroundStyle(AppColors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            // R-4.1.3, said out loud at the moment of purchase.
            Text("paywall.keeps.data")
                .font(AppFonts.footnote)
                .foregroundStyle(AppColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, Spacing.s)
        }
    }

    private func planPicker(_ plans: [SubscriptionPlan]) -> some View {
        // AnyLayout again: two plan chips do not fit side by side at AX5.
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s))
            : AnyLayout(HStackLayout(spacing: Spacing.s))

        return layout {
            ForEach(plans) { plan in
                Button {
                    HapticFeedback.impact(.light)
                    viewModel?.select(plan)
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(Self.periodName(plan.period))
                            .font(AppFonts.footnote)
                            .foregroundStyle(AppColors.textSecondary)
                        Text(verbatim: plan.displayPrice)
                            .font(AppFonts.headline.monospacedDigit())
                            .foregroundStyle(AppColors.textPrimary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(Spacing.m)
                    .background(planBorder(isSelected: viewModel?.selected == plan))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(viewModel?.selected == plan ? [.isSelected] : [])
            }
        }
    }

    /// Extracted because the inline version exceeded the Swift type checker's
    /// budget — the same limit `WindowRankingUseCase` hit.
    private func planBorder(isSelected: Bool) -> some View {
        RoundedRectangle(cornerRadius: AppTheme.Radius.card)
            .strokeBorder(
                isSelected ? AppColors.textPrimary : AppColors.border,
                lineWidth: isSelected ? 2 : 1
            )
    }

    /// AC5 — App Store Guideline 3.1.2. Price, period, renewal, and both legal
    /// links, above the fold. A rejection risk, not a nicety.
    private var terms: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(verbatim: termsText)
                .font(AppFonts.caption)
                .foregroundStyle(AppColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            // The two links wrapped mid-phrase at AX5 — "Terms" above "of
            // Use" — on the one block App Store review reads.
            let linkLayout = dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.xs))
                : AnyLayout(HStackLayout(spacing: Spacing.m))

            linkLayout {
                Link(String(localized: "paywall.terms.privacy"), destination: Self.privacyURL)
                Link(String(localized: "paywall.terms.tos"), destination: Self.termsURL)
            }
            .font(AppFonts.caption)
        }
    }

    private var termsText: String {
        guard let plan = viewModel?.selected else { return "" }
        if plan.hasIntroductoryOffer {
            return String(
                format: String(localized: "paywall.terms.trial"), plan.displayPrice
            )
        }
        return String(
            format: String(localized: "paywall.terms.format"),
            plan.displayPrice, Self.periodName(plan.period)
        )
    }

    private var cta: some View {
        Button {
            Task { await viewModel?.purchase() }
        } label: {
            Text(ctaTitle)
        }
        .buttonStyle(PrimaryButtonStyle(
            isLoading: viewModel?.isPurchasing ?? false,
            reduceMotion: reduceMotion
        ))
        // AC6: disabled from the FIRST tap. The view model guards the same
        // thing, because a second tap can land in the same frame.
        .disabled(viewModel?.isPurchasing ?? false)
    }

    private var ctaTitle: String {
        (viewModel?.selected?.hasIntroductoryOffer ?? false)
            ? String(localized: "paywall.cta.trial")
            : String(localized: "paywall.cta.subscribe")
    }

    /// Pinned with the button that caused it, so it is on screen at every size.
    @ViewBuilder
    private var purchaseMessage: some View {
        if let message = viewModel?.purchaseMessage {
            Text(verbatim: message)
                .font(AppFonts.footnote)
                .foregroundStyle(AppColors.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var restoreButton: some View {
        Button(String(localized: "paywall.restore")) {
            Task { await viewModel?.restore() }
        }
        .font(AppFonts.footnote)
        .foregroundStyle(AppColors.textSecondary)
        .frame(maxWidth: .infinity)
        .disabled(viewModel?.isPurchasing ?? false)
    }

    /// Plain strings, not `LocalizedStringKey`: that type is not `Hashable`,
    /// so it cannot be a `ForEach` identity.
    private static let featureKeys: [String] = [
        "paywall.feature.spots",
        "paywall.feature.rules",
        "paywall.feature.horizon",
        "paywall.feature.activity",
    ]

    private static func periodName(_ period: SubscriptionPlan.Period) -> String {
        switch period {
        case .monthly: return String(localized: "paywall.period.monthly")
        case .annual:  return String(localized: "paywall.period.annual")
        }
    }

    /// Placeholders until the real pages exist. Non-optional by construction —
    /// a force-unwrapped URL on the paywall would crash the one screen that
    /// takes money.
    private static let privacyURL = URL(string: "https://tidewindow.app/privacy")
        ?? URL(fileURLWithPath: "/")
    private static let termsURL =
        URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")
        ?? URL(fileURLWithPath: "/")

    private func start() async {
        if viewModel == nil {
            viewModel = deps.makePaywallViewModel(context: context)
        }
        await viewModel?.load()
    }
}
