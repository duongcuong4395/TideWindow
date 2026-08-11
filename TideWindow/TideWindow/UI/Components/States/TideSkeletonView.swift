//
//  TideSkeletonView.swift
//  TideWindow
//
//  The app's loading state. **Not** a generic shimmer rectangle — that is why
//  this is `TideSkeletonView` and not `SkeletonView`.
//
//  PRD §0.5.6 signal 3: a flat 1.5pt horizontal baseline in `colorSkeleton`
//  spanning the card, which resolves into the real tide curve when data lands.
//  It is literally the curve at zero amplitude, so the shape of the screen never
//  changes between skeleton and content — the layout does not jump, because
//  nothing moved.
//
//  H-07: a `ProgressView` spinner is forbidden for content loading. The only
//  sanctioned spinner in the app is inside a submit button.
//

import SwiftUI

struct TideSkeletonView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// 0→1 sweep position of the shimmer highlight.
    @State private var phase: CGFloat = 0
    @State private var isAnimating = false

    var body: some View {
        GeometryReader { geo in
            ZStack {
                baseline(width: geo.size.width)
                if reduceMotion == false {
                    highlight(width: geo.size.width)
                }
            }
            .frame(height: geo.size.height, alignment: .center)
        }
        // Decorative: VoiceOver reads the surrounding row, not the placeholder.
        .accessibilityHidden(true)
        .onAppear(perform: startIfNeeded)
        .onDisappear {
            // Mandatory: an un-cancelled repeatForever keeps a display link
            // alive off-screen and shows up as battery drain (§20.1).
            isAnimating = false
            phase = 0
        }
    }

    private func baseline(width: CGFloat) -> some View {
        Rectangle()
            .fill(AppColors.skeleton)
            .frame(width: width, height: AppTheme.curveStroke)
    }

    private func highlight(width: CGFloat) -> some View {
        Rectangle()
            .fill(
                LinearGradient(
                    stops: [
                        .init(color: AppColors.skeleton, location: 0),
                        .init(color: AppColors.surface, location: 0.5),
                        .init(color: AppColors.skeleton, location: 1),
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .frame(width: width * 0.3, height: AppTheme.curveStroke)
            .offset(x: (phase * width * 1.3) - (width * 0.65))
    }

    private func startIfNeeded() {
        guard isAnimating == false, reduceMotion == false else { return }
        isAnimating = true
        withAnimation(AppMotion.skeletonShimmer) {
            phase = 1
        }
    }
}

#Preview {
    TideSkeletonView()
        .frame(height: 80)
        .padding()
        .background(AppColors.background)
}
