//
//  SpokenWind.swift
//  TideWindow
//
//  PRD §19.1 asks VoiceOver for "gust 9 knots from northwest". The screen has
//  room for "gust 9 kt from NW", which is read out as letters.
//

import Foundation

enum SpokenWind {
    /// Wind text as written on screen, with its abbreviations as words.
    ///
    /// Works on the finished text because a window's rationale is stored that way.
    static func expand(_ text: String) -> String {
        text.replacing(/[A-Za-z]+/) { match in words[String(match.output)] ?? String(match.output) }
    }

    private static let words = [
        "kt": String(localized: "unit.knots.spoken"),
        String(localized: "compass.n"): String(localized: "compass.n.spoken"),
        String(localized: "compass.ne"): String(localized: "compass.ne.spoken"),
        String(localized: "compass.e"): String(localized: "compass.e.spoken"),
        String(localized: "compass.se"): String(localized: "compass.se.spoken"),
        String(localized: "compass.s"): String(localized: "compass.s.spoken"),
        String(localized: "compass.sw"): String(localized: "compass.sw.spoken"),
        String(localized: "compass.w"): String(localized: "compass.w.spoken"),
        String(localized: "compass.nw"): String(localized: "compass.nw.spoken"),
    ]
}
