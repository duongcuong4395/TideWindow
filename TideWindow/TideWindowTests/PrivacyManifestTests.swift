//
//  PrivacyManifestTests.swift
//  TideWindowTests
//
//  PRD §20.4. App Store Connect refuses a build that uses one of these APIs
//  without declaring it, and declaring one that is not used is a false statement.
//

import Foundation
import Testing
@testable import TideWindow

@Suite("Privacy manifest — PRD 20.4")
struct PrivacyManifestTests {

    /// Apple's five categories, with the names they are used by in Swift.
    private static let requiredReasonAPIs: [String: [String]] = [
        "NSPrivacyAccessedAPICategoryUserDefaults": ["UserDefaults", "@AppStorage"],
        "NSPrivacyAccessedAPICategoryFileTimestamp": [
            "creationDate", "modificationDate", "contentModificationDate", "creationDateKey",
            "attributesOfItem", "getattrlist", "fstat(", "lstat(", " stat(",
        ],
        "NSPrivacyAccessedAPICategorySystemBootTime": ["systemUptime", "mach_absolute_time"],
        "NSPrivacyAccessedAPICategoryDiskSpace": [
            "volumeAvailableCapacity", "volumeTotalCapacity", "systemFreeSize", "systemSize",
            "attributesOfFileSystem", "statfs(", "statvfs(",
        ],
        "NSPrivacyAccessedAPICategoryActiveKeyboards": ["activeInputModes"],
    ]

    private func manifest() throws -> [String: Any] {
        let url = try #require(
            Bundle.main.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"),
            "the manifest is not in the app"
        )
        let plist = try PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil)
        return try #require(plist as? [String: Any])
    }

    /// The code of every Swift file in a target folder, comments left out.
    private func code(in folder: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: folder)
        let files = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil)?
            .compactMap { $0 as? URL }
            .filter { $0.pathExtension == "swift" } ?? []
        try #require(files.isEmpty == false, "no sources in \(folder)")
        return try files
            .map { try String(contentsOf: $0, encoding: .utf8) }
            .joined(separator: "\n")
            .components(separatedBy: "\n")
            .filter { $0.trimmingCharacters(in: .whitespaces).hasPrefix("//") == false }
            .joined(separator: "\n")
    }

    private func categories(usedIn code: String) -> Set<String> {
        Set(Self.requiredReasonAPIs.filter { $0.value.contains(where: code.contains) }.keys)
    }

    @Test("The manifest declares exactly the APIs the app uses")
    func declaresWhatIsUsed() throws {
        let entries = try #require(manifest()["NSPrivacyAccessedAPITypes"] as? [[String: Any]])
        let declared = Set(entries.compactMap { $0["NSPrivacyAccessedAPIType"] as? String })
        #expect(try categories(usedIn: code(in: "TideWindow")) == declared)
        for entry in entries {
            let reasons = entry["NSPrivacyAccessedAPITypeReasons"] as? [String] ?? []
            #expect(reasons.isEmpty == false, "\(entry) gives no reason")
        }
    }

    /// The extension is a bundle of its own and would need its own manifest.
    @Test("The widget uses no API that needs a reason")
    func widgetNeedsNoManifest() throws {
        #expect(try categories(usedIn: code(in: "TideWindowWidget")).isEmpty)
    }

    /// The Data Sources screen said that spots were in the user's iCloud while
    /// the app had no entitlement for it (G16).
    @Test("The app speaks of iCloud only if it can sync")
    func iCloudClaimMatchesEntitlements() throws {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "TideWindow/App/TideWindow.entitlements")
        let plist = try PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil)
        let entitlements = try #require(plist as? [String: Any])
        let canSync = entitlements.keys.contains("com.apple.developer.icloud-services")
        let text = String(localized: "data_sources.privacy.body")
        #expect(text != "data_sources.privacy.body", "the text is missing")
        #expect(text.contains("iCloud") == canSync, "\(text)")
    }

    /// Add Spot always said "Location is off", to users whose location was on:
    /// the app never asks for it (G5).
    @Test("No screen says that location is off while the app never reads it")
    func locationClaimMatchesTheCode() throws {
        let readsLocation = try ["CLLocationManager", "CLLocationUpdate"]
            .contains(where: code(in: "TideWindow").contains)
        let screens = try code(in: "TideWindow/Features")
        let saysItIsOff = ["error.geo.location_denied", "locationPermissionDenied"]
            .contains(where: screens.contains)
        #expect(saysItIsOff == false || readsLocation)
    }

    /// Provenance said that predictions need no network. They come from NOAA (G20).
    @Test("Provenance says that predictions are downloaded")
    func provenanceNamesTheDownload() {
        let text = String(localized: "provenance.checked.footer")
        #expect(text.contains("downloaded from NOAA"), "\(text)")
        #expect(text.contains("do not need a network") == false, "\(text)")
    }

    /// No analytics, no server of ours, no device location. If one is added,
    /// this has to change with it, and so does the App Store privacy label.
    @Test("The app declares no tracking and no collected data")
    func noTracking() throws {
        let manifest = try manifest()
        #expect(manifest["NSPrivacyTracking"] as? Bool == false)
        #expect((manifest["NSPrivacyTrackingDomains"] as? [Any])?.isEmpty == true)
        #expect((manifest["NSPrivacyCollectedDataTypes"] as? [Any])?.isEmpty == true)
        for sdk in ["CLLocationManager", "CLLocationUpdate", "MXMetricManager", "ATTrackingManager", "ASIdentifierManager"] {
            #expect(try code(in: "TideWindow").contains(sdk) == false, "\(sdk)")
        }
    }
}
