//
//  LocalizationTests.swift
//  TideWindowTests
//
//  A missing String Catalog key does not crash and does not warn at runtime — it
//  renders as the key itself ("error.network.unavailable") in the UI. That is
//  the kind of defect that reaches TestFlight, so it is asserted here.
//

import Foundation
import Testing
@testable import TideWindow

@Suite("Localization")
struct LocalizationTests {

    /// Every `AppError` must resolve to real copy, not to its key.
    @Test("Every AppError produces localized copy, not a raw key")
    func everyErrorIsLocalized() {
        let allErrors: [AppError] = [
            .networkUnavailable,
            .requestTimedOut(service: "CO-OPS"),
            .predictionsUnavailable(stationId: "9414815"),
            .predictionGap(stationId: "9414815", from: .now, to: .now),
            .predictionHorizonExceeded(maximumDays: 3650),
            .noStationInRange(kilometers: 40),
            .locationPermissionDenied,
            .forecastRejected(reason: "403"),
            .forecastUnavailable,
            .accessPointsUnavailable,
            .validationFailed(field: "gustCutoffKnots", reason: "below comfort"),
            .liveActivityUnavailable(reason: "disabled"),
            .windowAlreadyArmed(spotName: "Cove B"),
            .entitlementRequired(feature: "custom rules"),
            .purchaseFailed(underlying: "unverified"),
            .syncConflict(entityId: "spot-1"),
            .dataInvalidated(reason: "station changed"),
        ]

        for error in allErrors {
            let description = error.errorDescription

            #expect(description != nil, "\(error.code) has no errorDescription")

            guard let description else { continue }

            // An unresolved catalog key comes back as the key itself.
            #expect(
                description.contains("error.") == false,
                "\(error.code) fell back to its raw key: \(description)"
            )
            #expect(description.isEmpty == false, "\(error.code) resolved to empty copy")
        }
    }

    /// R-4.2.1 — attribution is a licence obligation for MET Norway (CC BY 4.0)
    /// and OpenStreetMap (ODbL), not a nicety. Missing copy here is a compliance
    /// problem, not a cosmetic one.
    @Test("Attribution strings are present and name their source")
    func attributionStringsExist() {
        let osm = String(localized: "attribution.osm")
        let met = String(localized: "attribution.met_norway")
        let noaa = String(localized: "attribution.noaa")

        #expect(osm.contains("OpenStreetMap"))
        #expect(osm.contains("ODbL"))
        #expect(met.contains("MET Norway"))
        #expect(met.contains("CC BY 4.0"))
        #expect(noaa.contains("NOAA"))
    }

    /// §14.6 ships final copy, not placeholders. If one of these regresses to a
    /// key, an empty state renders as gibberish at exactly the moment a
    /// first-run user is deciding whether to keep the app.
    /// CORRECTED 2026-08-15 (TASK_6.4). This asserted `windows.empty.no_spots.*`
    /// — a key family `WindowsView` does not use and never did; it renders
    /// `windows.no_spots.*`. The test passed because the keys RESOLVED, not
    /// because the screen showed them, so it was verifying copy no user could
    /// reach while the real strings went unchecked.
    ///
    /// Found by the orphan sweep: those three keys were referenced by nothing
    /// but this test.
    @Test("Empty-state copy resolves")
    func emptyStateCopyResolves() {
        let headline = String(localized: "windows.no_spots.headline")
        let body = String(localized: "windows.no_spots.body")
        let cta = String(localized: "windows.no_spots.cta")

        #expect(headline.hasPrefix("windows.") == false, "must resolve, not echo the key")
        #expect(body.hasPrefix("windows.") == false)
        #expect(cta == "Add a Spot", "same action, same spelling as the Spots empty state")

        // The OTHER empty state — spots exist, but nothing scores. A different
        // situation needing different copy and a different CTA.
        let loosen = String(localized: "windows.empty.cta")
        #expect(loosen.hasPrefix("windows.") == false)
        #expect(loosen != cta, "two different nothings must not offer the same action")
    }
}
