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
            spot("Bodega Head North Jetty", 38.3033, -123.0553, instant, index: 0),
            spot("Drakes Estero", 38.0388, -122.9300, instant, index: 1),
            spot("Tomales Bay Flats", 38.1400, -122.8800, instant, index: 2),
            spot("Lawson's Landing", 38.2286, -122.9631, instant, index: 3),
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

    private static func tightenedEbb() -> WindowRule {
        var rule = RulePresets.lastOfTheEbb()
        rule.gustComfortKnots = 4
        rule.gustCutoffKnots = 12
        rule.heightMaxMeters = 0.4
        rule.cloudMaxPercent = 5
        return rule
    }

    private static func spot(
        _ name: String, _ latitude: Double, _ longitude: Double,
        _ instant: Date, index: Int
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
            stationId: "9414290"
        )
    }
}
#endif
