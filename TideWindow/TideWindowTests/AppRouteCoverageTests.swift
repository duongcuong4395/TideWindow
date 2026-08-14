//
//  AppRouteCoverageTests.swift
//  TideWindowTests
//
//  The mechanism for a defect that shipped FOUR times.
//
//  `.windows`, `.factorBreakdown`, `.ruleEditor` and `.paywall` each reached
//  production code pointing at the Phase 3 scaffold. Three of them already had
//  live call sites routing to them. Every one was found by a human looking at a
//  screenshot; none was found by a test, a gate, or the compiler.
//
//  `destination(for:)` is a `@ViewBuilder` returning an opaque type, so no test
//  can ask what it built. What a test CAN enforce is that the declared list of
//  unresolved routes stays honest — so wiring a route without updating it, or
//  updating it without wiring the route, is a failure rather than a discovery.
//

import Foundation
import Testing
@testable import TideWindow

@Suite("Route coverage")
struct AppRouteCoverageTests {

    /// Guards the guard. A route missing from `allDeclaredRoutes` is invisible
    /// to every assertion below, which would make this whole suite pass while
    /// the case it was written for goes unchecked.
    @Test("Every case in AppRoute appears in allDeclaredRoutes")
    func everyDeclaredRouteIsListed() throws {
        let source = try String(
            contentsOf: URL(fileURLWithPath: #filePath)
                .deletingLastPathComponent()          // TideWindowTests
                .deletingLastPathComponent()          // repo root
                .appending(path: "TideWindow/App/AppRoute.swift"),
            encoding: .utf8
        )

        // The `case` lines inside `enum AppRoute`, up to the closing brace.
        guard let enumStart = source.range(of: "enum AppRoute:") else {
            Issue.record("could not find `enum AppRoute:` — did the file move?")
            return
        }
        let body = source[enumStart.upperBound...]
        let end = body.range(of: "\n}") ?? body.startIndex..<body.startIndex
        let declared = body[..<end.lowerBound]
            .split(separator: "\n")
            .compactMap { line -> String? in
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                guard trimmed.hasPrefix("case ") else { return nil }
                return trimmed
                    .dropFirst("case ".count)
                    .prefix { $0.isLetter || $0.isNumber }
                    .description
            }

        let listed = Set(AppRoute.allDeclaredRoutes.map(\.caseName))
        let missing = Set(declared).subtracting(listed)

        #expect(
            missing.isEmpty,
            "AppRoute case(s) \(missing.sorted()) are not in allDeclaredRoutes, so nothing checks whether they resolve"
        )
        #expect(declared.count == AppRoute.allDeclaredRoutes.count)
    }

    /// The actual guard: the declared list is checked against what
    /// `destination(for:)` REALLY handles, by reading its source.
    ///
    /// The first version of this test compared `unresolvedRoutes` only against
    /// the names in `AppRoute`, so it passed while the list omitted `.paywall`
    /// and `.accessPoints` — both genuinely unresolved. A guard against
    /// "route silently unwired" that cannot detect an unwired route is the
    /// same class of thing it was written to catch.
    @Test("The unresolved list matches what destination(for:) actually handles")
    func unresolvedListMatchesTheSource() throws {
        let wired = try Self.routesHandledByRootView()
        let declaredUnresolved = RootView.unresolvedRoutes
        let all = Set(AppRoute.allDeclaredRoutes.map(\.caseName))

        let wiredButDeclaredUnresolved = wired.intersection(declaredUnresolved)
        #expect(
            wiredButDeclaredUnresolved.isEmpty,
            "\(wiredButDeclaredUnresolved.sorted()) are wired but still listed as unresolved — remove them from the list"
        )

        let unwiredAndUndeclared = all.subtracting(wired).subtracting(declaredUnresolved)
        #expect(
            unwiredAndUndeclared.isEmpty,
            "\(unwiredAndUndeclared.sorted()) fall through to ScaffoldPlaceholder without being declared unresolved — this is the bug that shipped four times"
        )

        let stale = declaredUnresolved.subtracting(all)
        #expect(stale.isEmpty, "unresolvedRoutes names \(stale.sorted()), which are not AppRoute cases")
    }

    /// Parses the `case .name` labels inside `destination(for:)`.
    ///
    /// Source parsing rather than reflection because the function is a
    /// `@ViewBuilder` returning an opaque type — there is nothing to reflect on
    /// at runtime, and the alternative is trusting a hand-maintained list,
    /// which is what failed four times.
    static func routesHandledByRootView() throws -> Set<String> {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "TideWindow/App/RootView.swift")
        let source = try String(contentsOf: url, encoding: .utf8)

        guard let start = source.range(of: "func destination(for route: AppRoute)") else {
            Issue.record("destination(for:) not found — did RootView change shape?")
            return []
        }
        // Up to the `default:` that catches everything still unbuilt.
        let body = source[start.upperBound...]
        let end = body.range(of: "\n        default:")
        let region = end.map { body[..<$0.lowerBound] } ?? body

        var handled: Set<String> = []
        for line in region.split(separator: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard trimmed.hasPrefix("case .") else { continue }
            // `case .spotDetail(let a, let b):` and `case .windows:` alike.
            let name = trimmed.dropFirst("case .".count).prefix { $0.isLetter || $0.isNumber }
            if name.isEmpty == false { handled.insert(String(name)) }
        }
        return handled
    }

    /// Every route that a shipped screen already LINKS TO must resolve. This is
    /// the specific shape all four bugs had: a working button pointing at a
    /// scaffold.
    @Test("No route with a live call site is left unresolved")
    func routesWithCallSitesResolve() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "TideWindow")

        let swiftFiles = FileManager.default
            .enumerator(at: root, includingPropertiesForKeys: nil)?
            .compactMap { $0 as? URL }
            .filter { $0.pathExtension == "swift" } ?? []

        var linked: Set<String> = []
        for file in swiftFiles {
            guard let text = try? String(contentsOf: file, encoding: .utf8) else { continue }
            for name in RootView.unresolvedRoutes where text.contains("router.go(to: .\(name)") {
                linked.insert(name)
            }
        }

        #expect(
            linked.isEmpty,
            "route(s) \(linked.sorted()) have a live `router.go(to:)` call site but fall through to ScaffoldPlaceholder"
        )
    }
}

@Suite("Station provenance freshness")
struct StationFreshnessTests {

    private func station(fetched: Date) -> Station {
        Station(
            id: "9414290", name: "SAN FRANCISCO (Golden Gate)",
            latitude: 37.8063, longitude: -122.4659,
            stationType: .harmonic, datum: "MLLW",
            timeZoneIdentifier: "America/Los_Angeles",
            lastMetadataFetch: fetched
        )
    }

    /// `BundledStationIndex` sets `.distantPast` because a bundled record was
    /// never fetched. Formatting it renders "1 Jan 1 at 07:06", which the
    /// Provenance capture showed verbatim — a nonsense date on the one screen
    /// whose entire job is making the data trustworthy.
    @Test("A bundled station is recognised rather than date-formatted")
    func bundledStationIsRecognised() {
        #expect(station(fetched: .distantPast).isFromBundledSnapshot)
    }

    @Test("A genuinely refreshed station is not treated as bundled")
    func refreshedStationIsNotBundled() {
        #expect(station(fetched: Date(timeIntervalSince1970: 1_786_000_000)).isFromBundledSnapshot == false)
        #expect(station(fetched: Date(timeIntervalSince1970: 1)).isFromBundledSnapshot == false)
    }
}
