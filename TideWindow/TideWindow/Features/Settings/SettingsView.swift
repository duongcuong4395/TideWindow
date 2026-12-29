//
//  SettingsView.swift
//  TideWindow
//
//  Tab 3 root (§12.2). R-3.1.1 · R-4.1.2 · R-4.2.1 · E04-F02 AC3.
//

import SwiftUI

struct SettingsView: View {
    @Environment(AppDependencies.self) private var deps
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let onDataSources: () -> Void
    let onPaywall: () -> Void

    @State private var restoreMessage: String?
    @State private var isRestoring = false

    var body: some View {
        @Bindable var settings = deps.settings

        List {
            Section {
                // R-3.1.1. `ArmWindowViewModel` has taken this as a parameter
                // since F-004, carrying the PRD default; this is the screen
                // that supplies the user's real value.
                Stepper(value: $settings.armLeadMinutes, in: 5...240, step: 5) {
                    ThresholdLabel(
                        title: String(localized: "settings.lead.label"),
                        value: String(
                            format: String(localized: "settings.lead.format"),
                            settings.armLeadMinutes
                        )
                    )
                }
            } header: {
                Text("settings.section.arming")
                    .foregroundStyle(AppColors.primary)
            } footer: {
                Text("settings.lead.footer")
                    .foregroundStyle(AppColors.textSecondary)
            }
            .listRowBackground(AppColors.surface)

            Section {
                Stepper(
                    value: $settings.horizonDays,
                    in: 1...(deps.entitlements.isPro ? 30 : EntitlementLimits.freeHorizonDays),
                    step: 1
                ) {
                    ThresholdLabel(
                        title: String(localized: "settings.horizon.label"),
                        value: String(
                            format: String(localized: "settings.horizon.format"),
                            settings.effectiveHorizonDays(for: deps.entitlements.current)
                        )
                    )
                }
                if deps.entitlements.isPro == false {
                    Button(String(localized: "settings.horizon.upgrade"), action: onPaywall)
                        .font(AppFonts.footnote)
                }
            } header: {
                Text("settings.section.horizon")
                    .foregroundStyle(AppColors.primary)
            } footer: {
                // R-4.1.2 stated where the limit bites, not only on the paywall.
                Text("settings.horizon.footer")
                    .foregroundStyle(AppColors.textSecondary)
            }
            .listRowBackground(AppColors.surface)

            Section {
                if deps.entitlements.isPro {
                    Label(String(localized: "settings.pro.active"), systemImage: "checkmark")
                        .foregroundStyle(AppColors.textSecondary)
                } else {
                    Button(String(localized: "settings.pro.cta"), action: onPaywall)
                }

                // E04-F02 AC3: "Restore Purchases is present on the paywall AND
                // in Settings." A user who reinstalls looks here first.
                Button(String(localized: "paywall.restore")) {
                    Task { await restore() }
                }
                .disabled(isRestoring)

                if let restoreMessage {
                    Text(verbatim: restoreMessage)
                        .font(AppFonts.footnote)
                        .foregroundStyle(AppColors.textSecondary)
                }
            } header: {
                Text("settings.section.subscription")
                    .foregroundStyle(AppColors.primary)
            }
            .listRowBackground(AppColors.surface)

            Section {
                Button(action: onDataSources) {
                    HStack {
                        Text("settings.data_sources")
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(AppFonts.footnote)
                            .foregroundStyle(AppColors.textSecondary)
                            // AC12-class: the chevron is a DIRECTION, so it
                            // must flip under RTL. A glyph that does not is the
                            // same defect class as an unmirrored arrow.
                            .flipsForRightToLeftLayoutDirection(true)
                    }
                }
                .foregroundStyle(AppColors.textPrimary)
            } header: {
                Text("settings.section.about")
                    .foregroundStyle(AppColors.primary)
            } footer: {
                // R-4.2.1: attribution is a licence obligation, so a pointer to
                // it lives on the screen a user actually opens.
                Text("settings.about.footer")
                    .foregroundStyle(AppColors.textSecondary)
            }
            .listRowBackground(AppColors.surface)
        }
        .onWater()
        .seaChrome()
        .navigationTitle(Text("settings.title"))
        .navigationBarTitleDisplayMode(.inline)
        // TASK_5.2: read from the ONE store. Settings was caching its own
        // copy, so a purchase made on the paywall it links to did not change
        // what it showed.
        .task { await deps.entitlements.refresh() }
    }

    private func restore() async {
        isRestoring = true
        defer { isRestoring = false }
        do {
            let result = try await deps.purchases.restore()
            await deps.entitlements.apply(result)
            restoreMessage = result == .pro
                ? String(localized: "settings.restore.success")
                : String(localized: "paywall.restore.none")
        } catch {
            restoreMessage = String(localized: "settings.restore.failed")
        }
    }
}

/// Shared label shape for the two steppers. A `Stepper`'s own label is a single
/// view, and a title-and-value row inside one needs the same AX5 treatment
/// every other threshold row in this app got.
struct ThresholdLabel: View {
    let title: String
    let value: String
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.xs))
            : AnyLayout(HStackLayout(spacing: Spacing.s))

        layout {
            Text(verbatim: title)
                .foregroundStyle(AppColors.textPrimary)
            if dynamicTypeSize.isAccessibilitySize == false { Spacer(minLength: 0) }
            Text(verbatim: value)
                .font(AppFonts.body.monospacedDigit())
                .foregroundStyle(AppColors.textSecondary)
        }
    }
}
