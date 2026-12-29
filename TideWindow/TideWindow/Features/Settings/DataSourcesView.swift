//
//  DataSourcesView.swift
//  TideWindow
//
//  R-4.2.1 — attribution. Pushed from Settings (§12.2).
//
//  This screen is a LICENCE OBLIGATION, not an about page. MET Norway requires
//  CC BY 4.0 credit and OpenStreetMap requires ODbL credit; shipping their data
//  without it is a licence breach, not a missing nicety. NOAA is public domain
//  and is credited anyway, because a user deciding whether to trust a number is
//  entitled to know where it came from (§0.5.4).
//

import SwiftUI

struct DataSourcesView: View {
    var body: some View {
        List {
            source(
                titleKey: "data_sources.tides.title",
                attributionKey: "attribution.noaa",
                bodyKey: "data_sources.tides.body",
                url: Self.noaaURL
            )
            source(
                titleKey: "data_sources.weather.title",
                attributionKey: "attribution.nws",
                bodyKey: "data_sources.nws.body",
                url: Self.nwsURL
            )
            source(
                titleKey: "data_sources.weather_backup.title",
                attributionKey: "attribution.met_norway",
                bodyKey: "data_sources.weather.body",
                url: Self.metNoURL
            )
            source(
                titleKey: "data_sources.access.title",
                attributionKey: "attribution.osm",
                bodyKey: "data_sources.access.body",
                url: Self.osmURL
            )

            Section {
                Text("data_sources.privacy.body")
                    .font(AppFonts.footnote)
                    .foregroundStyle(AppColors.textSecondary)
            } header: {
                Text("data_sources.privacy.title")
                    .foregroundStyle(AppColors.primary)
            }
            .listRowBackground(AppColors.surface)
        }
        .onWater()
        .seaChrome()
        .navigationTitle(Text("settings.data_sources"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func source(
        titleKey: LocalizedStringKey,
        attributionKey: LocalizedStringKey,
        bodyKey: LocalizedStringKey,
        url: URL
    ) -> some View {
        Section {
            // The attribution string itself, verbatim and selectable. A licence
            // credit paraphrased is not a licence credit.
            Text(attributionKey)
                .font(AppFonts.body)
                .foregroundStyle(AppColors.textPrimary)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)

            Text(bodyKey)
                .font(AppFonts.footnote)
                .foregroundStyle(AppColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            Link(destination: url) {
                HStack {
                    Text("data_sources.learn_more")
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(AppFonts.footnote)
                        .accessibilityHidden(true)
                }
            }
        } header: {
            Text(titleKey)
                .foregroundStyle(AppColors.primary)
        }
        .listRowBackground(AppColors.surface)
    }

    // Non-optional by construction — a force-unwrapped URL on a licence screen
    // would crash the page that proves compliance.
    private static let noaaURL =
        URL(string: "https://tidesandcurrents.noaa.gov/") ?? URL(fileURLWithPath: "/")
    private static let nwsURL =
        URL(string: "https://www.weather.gov/disclaimer") ?? URL(fileURLWithPath: "/")
    private static let metNoURL =
        URL(string: "https://api.met.no/doc/License") ?? URL(fileURLWithPath: "/")
    private static let osmURL =
        URL(string: "https://www.openstreetmap.org/copyright") ?? URL(fileURLWithPath: "/")
}
