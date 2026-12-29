//
//  WaveShape.swift
//  TideWindow
//
//  The one drawing the app's look is built from: a body of water with a crest.
//

import SwiftUI

struct WaveShape: Shape {
    /// Crest to mean level, in points.
    var amplitude: CGFloat = 5
    var wavelength: CGFloat = 96
    /// 0...1 of a wavelength, so that two layers do not rise together.
    var phase: CGFloat = 0
    /// Water fills down from the crest, or, for a header, hangs from the top.
    var fillsUpward = false

    func path(in rect: CGRect) -> Path {
        func y(_ x: CGFloat) -> CGFloat {
            let level = fillsUpward ? rect.maxY - amplitude : rect.minY + amplitude
            return level + amplitude * sin((x / wavelength + phase) * 2 * .pi)
        }
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: y(0)))
        for x in stride(from: 0, through: rect.width, by: 2) {
            path.addLine(to: CGPoint(x: rect.minX + x, y: y(x)))
        }
        path.addLine(to: CGPoint(x: rect.maxX, y: y(rect.width)))
        let edge = fillsUpward ? rect.minY : rect.maxY
        path.addLine(to: CGPoint(x: rect.maxX, y: edge))
        path.addLine(to: CGPoint(x: rect.minX, y: edge))
        path.closeSubpath()
        return path
    }
}

/// The underside of a deep-water header: one crest, and a paler one behind it.
struct WaveEdge: View {
    static let height: CGFloat = 18

    var body: some View {
        ZStack(alignment: .top) {
            WaveShape(amplitude: 4, wavelength: 120, phase: 0.35, fillsUpward: true)
                .fill(AppColors.mid)
            WaveShape(amplitude: 4, wavelength: 96, fillsUpward: true)
                .fill(AppColors.deep)
                .padding(.bottom, 5)
        }
        .frame(height: Self.height)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}
