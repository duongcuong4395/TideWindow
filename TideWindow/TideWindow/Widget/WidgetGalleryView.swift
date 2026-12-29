//
//  WidgetGalleryView.swift
//  TideWindow
//
//  DEBUG-only. Every state E03-F02 can render, on one canvas, at the real
//  widget point sizes.
//
//  It exists because the widget cannot be captured where it lives. An unsigned
//  simulator build has no App Group, so a widget placed on the Home Screen
//  resolves no store and renders "No windows" in all four FW-16 captures — four
//  PNGs of the least interesting state, grading nothing. This renders the SAME
//  view code the extension ships, with content, so the composition can actually
//  be judged.
//

#if DEBUG
import SwiftUI
import WidgetKit

struct WidgetGalleryView: View {
    /// Apple's point sizes for a 6.1"/6.3" iPhone. Not approximations — a row
    /// that fits at the wrong width tells you nothing about the real one.
    private static let smallSide: CGFloat = 170
    private static let mediumWidth: CGFloat = 364

    private var entry: WindowEntry {
        let now = Date(timeIntervalSince1970: 1_786_000_000)
        let spots = FixtureData.spots(from: now)
        let windows = FixtureData.windows(for: spots, from: now)
        let namesById = Dictionary(
            spots.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first }
        )
        let ranked = windows.map {
            RankedWindow(
                window: $0,
                spotName: namesById[$0.spotId] ?? "—",
                timeZoneIdentifier: "America/Los_Angeles"
            )
        }
        return WindowTimeline.entries(from: ranked, start: now, hasSpots: true)[0]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                label("systemSmall — AC3: the single top-ranked window")
                tile(WindowWidgetView(entry: entry, forcedFamily: .systemSmall),
                     width: Self.smallSide)

                label("systemMedium — AC3: the top three")
                tile(WindowWidgetView(entry: entry, forcedFamily: .systemMedium),
                     width: Self.mediumWidth)

                label("AC5 — a tideOnly window carries the partial marker")
                tile(WindowWidgetView(entry: partialEntry, forcedFamily: .systemMedium),
                     width: Self.mediumWidth)

                label("AC2 — no spots at all. Actionable, so it gets a CTA.")
                tile(WindowWidgetView(
                        entry: WindowEntry(date: .now, windows: [], hasSpots: false),
                        forcedFamily: .systemSmall),
                     width: Self.smallSide)

                label("AC2 — spots, but no windows. NOT actionable; no CTA.")
                tile(WindowWidgetView(
                        entry: WindowEntry(date: .now, windows: [], hasSpots: true),
                        forcedFamily: .systemSmall),
                     width: Self.smallSide)
            }
            .padding()
        }
    }

    private var partialEntry: WindowEntry {
        var windows = entry.windows
        if let first = windows.first {
            var window = first.window
            window.confidence = .tideOnly
            windows[0] = RankedWindow(
                window: window, spotName: first.spotName,
                timeZoneIdentifier: first.timeZoneIdentifier
            )
        }
        return WindowEntry(date: entry.date, windows: windows, hasSpots: true)
    }

    private func label(_ text: String) -> some View {
        Text(verbatim: text)
            .font(.caption2.monospaced())
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func tile(_ content: some View, width: CGFloat) -> some View {
        content
            .padding(12)
            .frame(width: width, height: Self.smallSide, alignment: .topLeading)
            .environment(\.colorScheme, .dark)
            .background(WidgetPalette.deep, in: .rect(cornerRadius: 22))
            // A real widget host CLIPS to the tile. Without this the gallery
            // renders overflow the Home Screen would cut off, which makes the
            // fixture flatter the widget instead of testing it — the AX5
            // capture is the only place this defect was ever visible.
            .clipShape(.rect(cornerRadius: 22))
    }
}
#endif
