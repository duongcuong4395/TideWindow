//
//  FixtureData.swift
//  TideWindow
//
//  Content for `-screen` launches and previews. DEBUG only — this must never
//  be reachable from a shipped build, because a fixture spot is indistinguishable
//  from a real one once it is on screen.
//
//  Real US Pacific place names bound to a real CO-OPS station, because a screen
//  captured with "Spot 1 / Spot 2 / Spot 3" cannot be judged for the density the
//  design vocabulary specifies — "Bodega Head North Jetty" is the length of name
//  the row has to survive, and "Spot 1" is not.
//

#if DEBUG
import Foundation

enum FixtureData {

    /// Four spots around San Francisco and Point Reyes. Four rather than three
    /// so the ranked list is long enough to show a day boundary, and few enough
    /// to stay inside the free-tier cap the paywall screens assume.
    static func spots(from instant: Date) -> [Spot] {
        [
            // Each bound to the station that is GENUINELY nearest, from the
            // bundled CO-OPS snapshot, all within R-1.1.1's 40 km radius. The
            // first version bound every spot to San Francisco — up to 76 km —
            // which `StationBindingUseCaseImpl` would never produce, so Spot
            // Detail rendered a binding the app forbids.
            spot("Bodega Head North Jetty", 38.3033, -123.0553, instant, index: 0, station: "9415625"),
            spot("Drakes Estero", 38.0388, -122.9300, instant, index: 1, station: "9415020"),
            spot("Tomales Bay Flats", 38.1400, -122.8800, instant, index: 2, station: "9415320"),
            spot("Lawson's Landing", 38.2286, -122.9631, instant, index: 3, station: "9415469"),
        ]
    }

    /// A DIFFERENT rule per spot, so the four rows score differently through the
    /// real scoring path.
    ///
    /// This is not decoration. The first fixture gave every spot the same rule
    /// and the same station, so all four scored identically and every track
    /// rendered full-width — a screen whose entire composition rests on "two
    /// rows compare by length on a shared track" was captured with nothing to
    /// compare. FW-16 would have passed on a render that could not show the one
    /// property being graded.
    static func rules(for spots: [Spot]) -> [UUID: WindowRule] {
        let presets: [WindowRule] = [
            RulePresets.lastOfTheEbb(),
            RulePresets.dawnGlassOff(),
            RulePresets.deepMinusTide(),
            // A tighter variant of the ebb rule: same shape, gust thresholds the
            // fixture forecast only partly satisfies, so this row lands in the
            // .marginal band rather than at either extreme.
            tightenedEbb(),
        ]
        return Dictionary(
            uniqueKeysWithValues: zip(spots, presets).map { ($0.id, $1) }
        )
    }

    /// Varied so the ranked list has a real spread to compare, and so the
    /// breakdown shows a partial row rather than three full marks.
    static let windFactors: [Double] = [0.80, 0.45, 0.20, 0.05]

    /// The scoring engine's own weights, so the fixture cannot drift from the
    /// arithmetic the app performs.
    static func score(tide: Double, wind: Double, condition: Double) -> Int {
        Int((100 * (ScoringUseCaseImpl.tideWeight * tide
            + ScoringUseCaseImpl.windWeight * wind
            + ScoringUseCaseImpl.conditionWeight * condition)).rounded())
    }

    private static func tightenedEbb() -> WindowRule {
        var rule = RulePresets.lastOfTheEbb()
        rule.gustComfortKnots = 4
        rule.gustCutoffKnots = 12
        rule.heightMaxMeters = 0.4
        rule.cloudMaxPercent = 5
        return rule
    }

    /// Scored windows for the fixture spots.
    ///
    /// Without these, launching `-screen spotDetail` directly showed the empty
    /// state: windows are only written to the store by the Windows refresh, and
    /// a `-screen` launch goes straight to the target screen. A fixture that
    /// only populates one screen's dependencies makes every OTHER screen
    /// uncapturable — which is how a gate ends up grading an empty state.
    static func windows(for spots: [Spot], from instant: Date) -> [TideWindow] {
        spots.enumerated().flatMap { index, spot in
            (0..<2).map { offset in
                // Staggered so the curve has the window somewhere other than
                // dead centre, and so two spots do not coincide exactly.
                let start = instant.addingTimeInterval(
                    Double(index) * 3600 + Double(offset) * 11 * 3600 + 2 * 3600
                )
                return TideWindow(
                    id: UUID(uuid: (
                        0xF2, 0x00, 0x00, 0x00, 0x00, 0x00, 0x40, 0x00,
                        0x80, 0x00, 0x00, 0x00, 0x00, 0x00,
                        UInt8(index), UInt8(offset)
                    )),
                    spotId: spot.id,
                    startAt: start,
                    endAt: start.addingTimeInterval(2 * 3600 + 24 * 60),
                    midHeightMeters: 1.2 - Double(index) * 0.2,
                    // DERIVED from the factors, never hand-written beside them.
                    //
                    // The first version set score: [82, 74, 55, 41] alongside
                    // fixed factors of 1 / 0.8 / 1 — which the Factor Breakdown
                    // rendered as "50 + 24 + 20 pts" under a total of "82 of
                    // 100". The parts did not sum to the whole, on the one
                    // screen whose entire purpose is that the score can be
                    // taken apart and checked (§5.6, RK-14). A fixture that
                    // contradicts itself looks exactly like a product defect.
                    score: Self.score(tide: 1, wind: Self.windFactors[index % 4], condition: 1),
                    verdict: index == 0 ? .go : (index < 3 ? .marginal : .skip),
                    confidence: .full,
                    status: .scored,
                    tideFactor: 1,
                    windFactor: Self.windFactors[index % 4],
                    conditionFactor: 1,
                    rationale: "Falling tide, gust 9 kt from NW",
                    scoredAt: instant
                )
            }
        }
    }

    /// One the user armed, an hour after it ended. Its score has moved since.
    static func endedArmedWindow(for spots: [Spot], from instant: Date) -> [TideWindow] {
        windows(for: Array(spots.prefix(1)), from: instant).prefix(1).map { window in
            TideWindow(
                id: UUID(uuid: (
                    0xF3, 0x00, 0x00, 0x00, 0x00, 0x00, 0x40, 0x00,
                    0x80, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
                )),
                spotId: window.spotId,
                startAt: instant.addingTimeInterval(-3 * 3600), endAt: instant.addingTimeInterval(-3600),
                midHeightMeters: window.midHeightMeters, score: window.score, verdict: window.verdict,
                confidence: window.confidence, status: .armed, tideFactor: window.tideFactor,
                windFactor: window.windFactor, conditionFactor: window.conditionFactor,
                rationale: window.rationale, scoredAt: window.scoredAt, scoreAtArm: 88
            )
        }
    }

    /// Real OSM-shaped access points for the capture fixture.
    ///
    /// Named and unnamed deliberately mixed: an unnamed element falls back to
    /// its KIND in the row, and a fixture with every element named would never
    /// render that branch.
    static func accessPoints(for spots: [Spot], from instant: Date) -> [AccessPoint] {
        guard let spot = spots.first else { return [] }
        let rows: [(AccessKind, String?, Double)] = [
            (.parking, "Bodega Head Trailhead Lot", 180),
            (.slipway, "Spud Point Marina Ramp", 540),
            (.pier, nil, 890),
            (.footpath, "Bird Walk Coastal Access", 1240),
        ]
        return rows.enumerated().map { index, row in
            AccessPoint(
                id: "node/\(9_000 + index)",
                kind: row.0, name: row.1,
                latitude: spot.latitude, longitude: spot.longitude,
                distanceMeters: row.2,
                attribution: OverpassRequest.attribution,
                fetchedAt: instant
            )
        }
    }

    private static func spot(
        _ name: String, _ latitude: Double, _ longitude: Double,
        _ instant: Date, index: Int, station: String
    ) -> Spot {
        Spot(
            // Deterministic ids: a fixture that reshuffles between runs makes
            // `--diff` report a change on every capture.
            id: UUID(uuid: (
                0xF1, 0x00, 0x00, 0x00, 0x00, 0x00, 0x40, 0x00,
                0x80, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, UInt8(index)
            )),
            name: name,
            latitude: latitude, longitude: longitude,
            status: .active,
            createdAt: instant, updatedAt: instant,
            sortIndex: index,
            stationId: station
        )
    }
}
#endif
