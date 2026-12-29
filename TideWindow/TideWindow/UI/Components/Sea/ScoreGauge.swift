//
//  ScoreGauge.swift
//  TideWindow
//
//  A score as a water level in a porthole, with the number on it. The number is
//  what is compared; the level is what is seen first.
//

import SwiftUI

struct ScoreGauge: View {
    let score: Int
    /// 0...1. Separate from the score so that it can rise into place.
    let level: Double
    /// Amber water, for the one window that is the answer.
    let isAnswer: Bool

    @ScaledMetric(relativeTo: .headline) private var side: CGFloat = 52

    var body: some View {
        ZStack {
            // A pale glass under amber water, in both appearances, so that the
            // same dark number is readable above and below the waterline.
            Circle().fill(isAnswer ? AppColors.glass : AppColors.background)
            GeometryReader { proxy in
                WaveShape(amplitude: 2, wavelength: proxy.size.width * 0.8)
                    .fill(isAnswer ? AppColors.accent : AppColors.mid)
                    .frame(height: proxy.size.height * level + 2)
                    .frame(maxHeight: .infinity, alignment: .bottom)
            }
            .clipShape(.circle)
            Circle().strokeBorder(isAnswer ? AppColors.accent : AppColors.primary, lineWidth: 2)
            Text(verbatim: "\(score)")
                .font(AppFonts.numeric(AppFonts.headline))
                .foregroundStyle(isAnswer ? AppColors.onAccent : AppColors.textPrimary)
        }
        .frame(width: side, height: side)
        .accessibilityHidden(true)
    }
}
