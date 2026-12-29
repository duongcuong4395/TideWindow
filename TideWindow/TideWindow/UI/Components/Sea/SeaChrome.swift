//
//  SeaChrome.swift
//  TideWindow
//
//  What every screen shares: shallow water behind the content, deep water
//  behind the title, and a wave where they meet.
//

import SwiftUI

struct SeaChrome: ViewModifier {
    /// Off where the screen draws a deeper header of its own under the bar.
    let showsWave: Bool

    func body(content: Content) -> some View {
        ZStack(alignment: .top) {
            // Content scrolls under the crest, but not under the bar: on iOS 26
            // the bar's glass buttons take their shade from a scroll view
            // beneath them, and over pale water they turned pale under white
            // text. One point apart is enough.
            content
                .safeAreaPadding(.top, showsWave ? WaveEdge.height - 1 : 0)
                .padding(.top, 1)
            if showsWave {
                WaveEdge()
            } else {
                AppColors.deep.frame(height: 1)
            }
        }
        // The frame before the background, or it paints only behind content
        // that happens to fill the screen.
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(AppColors.background)
        .toolbarBackground(AppColors.deep, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        // The bar is dark in both appearances, so its text is light in both.
        .toolbarColorScheme(.dark, for: .navigationBar)
    }
}

extension View {
    func seaChrome(wave: Bool = true) -> some View {
        modifier(SeaChrome(showsWave: wave))
    }

    /// For what sits on deep water: every token takes its dark value, amber
    /// included. The light amber is 2.5:1 on that blue.
    func onDeepWater() -> some View {
        environment(\.colorScheme, .dark)
    }

    /// A `List` whose own grey gives way to the water behind it.
    func onWater() -> some View {
        scrollContentBackground(.hidden)
    }
}
