//
//  SolarPosition.swift
//  TideWindow
//
//  Civil twilight boundaries at a coordinate, for R-2.2.1's light factor.
//
//  Domain layer, Foundation only, and deliberately NOT a dependency: this is a
//  closed-form astronomical calculation with no I/O, so making it a protocol
//  would add a seam with nothing behind it (minimalism ladder rung 6). It IS
//  separated from the scoring formula so each can be tested against its own
//  reference values.
//
//  Algorithm: the standard NOAA solar-position equations. Civil twilight is the
//  −6° solar elevation crossing, which is the convention the PRD's "civil
//  twilight boundaries at the spot's coordinate" refers to.
//

import Foundation

enum SolarPosition {

    /// Civil twilight, the −6° elevation crossing.
    static let civilTwilightAngle = -6.0

    /// Sunrise itself: the upper limb on the horizon, with refraction.
    static let sunriseAngle = -0.833

    /// How long `LightPreference.dawn` lasts after sunrise. An assumption, not
    /// a sourced figure — see `RulePresets.dawnGlassOff`.
    static let dawnDuration: TimeInterval = 3 * 3600

    /// The daylight interval for `date` at a coordinate, civil-twilight to
    /// civil-twilight.
    ///
    /// - Returns: nil in polar conditions where the sun never crosses −6° —
    ///   above the Arctic circle in summer there is no "night" to score against.
    ///   CO-OPS coverage is US + Great Lakes, so this is reachable only in
    ///   northern Alaska, but returning nil beats returning a fabricated
    ///   sunrise.
    static func civilDaylight(on date: Date, latitude: Double, longitude: Double) -> DateInterval? {
        let day = julianDay(for: date)

        guard let sunrise = crossing(day: day, latitude: latitude, longitude: longitude, rising: true),
              let sunset = crossing(day: day, latitude: latitude, longitude: longitude, rising: false),
              sunset > sunrise
        else { return nil }

        return DateInterval(start: sunrise, end: sunset)
    }

    /// Fraction of `interval` that falls inside civil daylight, 0...1.
    ///
    /// R-2.2.1 uses this against a 0.5 threshold: a window is "day" when at
    /// least half of it is in daylight. Computing the fraction rather than
    /// testing the midpoint matters for a 2-hour slack window straddling dawn,
    /// which is exactly the "Dawn glass-off" preset's case.
    static func daylightFraction(
        of interval: DateInterval, latitude: Double, longitude: Double
    ) -> Double {
        guard interval.duration > 0 else { return 0 }

        // A window can straddle midnight, so consider the day before, the day
        // of, and the day after.
        var overlap: TimeInterval = 0
        for offset in [-1.0, 0.0, 1.0] {
            let probe = interval.start.addingTimeInterval(offset * 86_400)
            guard let daylight = civilDaylight(on: probe, latitude: latitude, longitude: longitude)
            else { continue }
            overlap += interval.intersection(with: daylight)?.duration ?? 0
        }

        return min(1, overlap / interval.duration)
    }

    /// The part of `interval` inside sunrise + 3 h, or nil when there is none —
    /// including polar conditions, where there is no sunrise to measure from.
    static func dawnOverlap(
        of interval: DateInterval, latitude: Double, longitude: Double
    ) -> DateInterval? {
        // Three probes for the same reason as `daylightFraction`.
        [-1.0, 0.0, 1.0]
            .compactMap { offset -> DateInterval? in
                let probe = interval.start.addingTimeInterval(offset * 86_400)
                guard let sunrise = crossing(
                    day: julianDay(for: probe), latitude: latitude, longitude: longitude,
                    rising: true, angle: sunriseAngle
                ) else { return nil }
                return interval.intersection(
                    with: DateInterval(start: sunrise, duration: dawnDuration)
                )
            }
            .max { $0.duration < $1.duration }
    }

    // MARK: - NOAA solar equations

    private static func julianDay(for date: Date) -> Double {
        // Unix epoch is JD 2440587.5.
        date.timeIntervalSince1970 / 86_400 + 2_440_587.5
    }

    private static func crossing(
        day: Double, latitude: Double, longitude: Double, rising: Bool,
        angle: Double = civilTwilightAngle
    ) -> Date? {
        // Julian century from J2000.
        let n = (day - 2_451_545.0 + 0.0008).rounded(.down)

        let meanSolarNoon = n - longitude / 360.0
        let meanAnomaly = (357.5291 + 0.98560028 * meanSolarNoon)
            .truncatingRemainder(dividingBy: 360)
        let m = meanAnomaly * .pi / 180

        let centre = 1.9148 * sin(m) + 0.0200 * sin(2 * m) + 0.0003 * sin(3 * m)
        let eclipticLongitude = (meanAnomaly + centre + 180 + 102.9372)
            .truncatingRemainder(dividingBy: 360)
        let lambda = eclipticLongitude * .pi / 180

        let solarTransit = 2_451_545.0 + meanSolarNoon
            + 0.0053 * sin(m) - 0.0069 * sin(2 * lambda)

        // Declination of the sun.
        let declination = asin(sin(lambda) * sin(23.4397 * .pi / 180))

        // Hour angle at the target elevation.
        let phi = latitude * .pi / 180
        let target = angle * .pi / 180
        let numerator = sin(target) - sin(phi) * sin(declination)
        let denominator = cos(phi) * cos(declination)

        let cosHourAngle = numerator / denominator
        // |cos| > 1 means the sun never reaches the angle that day — polar
        // day or polar night. There is no crossing to return.
        guard cosHourAngle >= -1, cosHourAngle <= 1 else { return nil }

        let hourAngle = acos(cosHourAngle) * 180 / .pi
        let julian = rising
            ? solarTransit - hourAngle / 360
            : solarTransit + hourAngle / 360

        return Date(timeIntervalSince1970: (julian - 2_440_587.5) * 86_400)
    }
}
