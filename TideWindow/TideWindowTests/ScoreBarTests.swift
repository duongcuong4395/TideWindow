//
//  ScoreBarTests.swift
//  TideWindowTests
//
//  The bar took its length once, when the row appeared. A refresh replaces the
//  saved list in place, so the text changed and the bar kept the old score.
//

import SwiftUI
import Testing
import UIKit
@testable import TideWindow

@Suite("Score bar", .serialized)
@MainActor
struct ScoreBarTests {

    private static let width = 400
    /// The bar's full length: the card less its padding, the gauge and the gap.
    private static let track = Double(width) - 2 * Spacing.l - 52 - Spacing.m
    private let id = UUID()

    private func row(score: Int) -> WindowRow {
        let start = Date(timeIntervalSince1970: 1_786_000_000)
        return WindowRow(ranked: RankedWindow(window: TideWindow(
            id: id, spotId: id, startAt: start, endAt: start.addingTimeInterval(7200),
            midHeightMeters: 1, score: score, verdict: .go, confidence: .full,
            status: .scored, tideFactor: 1, windFactor: 1, conditionFactor: 1,
            rationale: "Falling tide", scoredAt: start
        ), spotName: "Alpha"), isFirst: true)
    }

    /// The longest run of amber pixels, as a share of the track. The gauge is
    /// amber too, but at 52pt it is shorter than any bar measured here.
    private func barFraction(of view: UIView) throws -> Double {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(bounds: view.bounds, format: format).image { _ in
            view.drawHierarchy(in: view.bounds, afterScreenUpdates: true)
        }
        let source = try #require(image.cgImage)
        let (w, h) = (source.width, source.height)
        var pixels = [UInt8](repeating: 0, count: w * h * 4)
        let context = try #require(CGContext(
            data: &pixels, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.draw(source, in: CGRect(x: 0, y: 0, width: w, height: h))
        let longest = (0..<h).map { y in
            (0..<w).filter { x in
                let i = (y * w + x) * 4
                return pixels[i] > 200 && pixels[i + 2] < 130
            }.count
        }.max() ?? 0
        return Double(longest) / Self.track
    }

    /// Waits for the fill animation, for at most three seconds.
    private func settles(_ view: UIView, at expected: Double) async throws -> Double {
        var fraction = 0.0
        for _ in 0..<30 {
            try await Task.sleep(for: .milliseconds(100))
            fraction = try barFraction(of: view)
            if abs(fraction - expected) < 0.02 { break }
        }
        return fraction
    }

    @Test("The bar follows the score when a refresh changes it")
    func followsTheScore() async throws {
        let scene = try #require(UIApplication.shared.connectedScenes.first as? UIWindowScene)
        let host = UIHostingController(rootView: row(score: 85))
        let window = UIWindow(windowScene: scene)
        window.overrideUserInterfaceStyle = .light
        window.frame = CGRect(x: 0, y: 0, width: Self.width, height: 300)
        window.rootViewController = host
        window.isHidden = false
        defer { window.isHidden = true }

        let first = try await settles(host.view, at: 0.85)
        #expect(abs(first - 0.85) < 0.02, "got \(first)")

        host.rootView = row(score: 40)
        let second = try await settles(host.view, at: 0.40)
        #expect(abs(second - 0.40) < 0.02, "got \(second)")
    }
}
