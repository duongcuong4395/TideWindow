//
//  WidgetWindowRow.swift
//  TideWindow
//
//  E03-F02 AC3 · AC4 · AC5 · AC6. UI Spec: "[Widget row] / WidgetWindowRow /
//  static / none (widgets do not animate) / none".
//
//  In the APP target, compiled into the extension.
//
//  Not for tidiness: an unsigned simulator build has no App Group, so a widget
//  placed on the Home Screen can only ever render its empty state — FW-16 would
//  have four captures of "No windows" and nothing else. Living in the app lets
//  the `-screen widget` fixture render THIS code, with real content, at both
//  families. The alternative was a screen nobody ever looked at.
//

import SwiftUI
import WidgetKit

struct WindowWidgetView: View {
    let entry: WindowEntry
    @Environment(\.widgetFamily) private var environmentFamily
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Overrides the environment for the `-screen widget` fixture.
    ///
    /// `EnvironmentValues.widgetFamily` is read-only, so there is no way to
    /// inject a family from outside a real widget host — and without this the
    /// FW-16 capture could only ever show whichever family the environment
    /// happened to default to.
    var forcedFamily: WidgetFamily?

    private var family: WidgetFamily { forcedFamily ?? environmentFamily }

    var body: some View {
        content
            .widgetURL(WindowTimeline.tapURL(for: entry, showing: rowCount))
    }

    @ViewBuilder
    private var content: some View {
        if entry.isEmpty {
            emptyState
        } else {
            VStack(alignment: .leading, spacing: family == .systemSmall ? 4 : 6) {
                // AC3: small shows the single top-ranked window, medium the top
                // three. `prefix` on an already-ranked array — the view never
                // re-sorts, so it cannot disagree with the app about which
                // window is "the answer".
                ForEach(entry.windows.prefix(rowCount)) { ranked in
                    Link(destination: WindowTimeline.url(for: ranked) ?? fallbackURL) {
                        WidgetWindowRow(ranked: ranked, isCompact: family == .systemSmall)
                    }
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    /// AC3's "three", narrowed at accessibility type sizes.
    ///
    /// A widget tile is a FIXED canvas and the host clips it. A 170pt-tall
    /// medium tile fits exactly ONE row at AX5, where a name and a time line
    /// are each about as tall as a whole row is at default size.
    ///
    /// Arrived at by capture, twice. Three rows put the third outside the tile
    /// and over the content below. Two rows still cut the second row's time and
    /// score off at the tile edge — visible only because the fixture was made
    /// to clip like a real host, which is the point of it doing so.
    ///
    /// One whole row beats two sliced ones: AC3's count specifies the
    /// information hierarchy, not whether the user can read it.
    ///
    /// FLAGGED FOR PO: AC3 says medium shows three, unconditionally. It cannot
    /// at accessibility type sizes, and no wording in the AC anticipated that.
    private var rowCount: Int {
        Self.rowCount(family: family, dynamicTypeSize: dynamicTypeSize)
    }

    /// Lifted out of the View so it can be tested. A row count that only exists
    /// inside a `body` is verifiable exclusively by capturing pixels, and this
    /// one took two captures to get right.
    static func rowCount(family: WidgetFamily, dynamicTypeSize: DynamicTypeSize) -> Int {
        if dynamicTypeSize.isAccessibilitySize { return 1 }
        return family == .systemSmall ? 1 : 3
    }

    private var fallbackURL: URL {
        // Never a force-unwrap on a URL built from a UUID, even though it
        // cannot fail: the widget has no error path to fall into, so a crash
        // here is a blank slot on the user's Home Screen with no explanation.
        URL(string: "tidewindow://windows") ?? URL(fileURLWithPath: "/")
    }

    /// AC2. Two different nothings: no spots at all, versus spots with no
    /// windows in the next 48 hours. The first is fixable by the user right
    /// now and gets a CTA; the second is just the sea being uncooperative and
    /// must NOT nag them to add a spot they already have.
    @ViewBuilder
    private var emptyState: some View {
        if entry.hasSpots {
            VStack(alignment: .leading, spacing: 4) {
                Text("widget.no_windows.headline", bundle: .main)
                    .font(.headline)
                Text("widget.no_windows.body", bundle: .main)
                    .font(.caption)
                    .foregroundStyle(Color.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        } else {
            VStack(alignment: .leading, spacing: 4) {
                Text("widget.add_spot.headline", bundle: .main)
                    .font(.headline)
                    .foregroundStyle(Color.primary)
                Text("widget.add_spot.body", bundle: .main)
                    .font(.caption)
                    .foregroundStyle(Color.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}

struct WidgetWindowRow: View {
    let ranked: RankedWindow
    let isCompact: Bool
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// At accessibility sizes the small tile is too narrow for the time and the
    /// score side by side: the time was cut to its first word.
    private var isStacked: Bool { isCompact && dynamicTypeSize.isAccessibilitySize }

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(ranked.spotName)
                .font(isCompact ? .subheadline.weight(.semibold) : .footnote.weight(.semibold))
                // `Color.primary`, not the hierarchical `.primary`. Inside a
                // `Link` the base foreground style IS the accent, so the
                // hierarchical style resolves against it and stays blue — which
                // is exactly what the second capture showed, byte-identical to
                // the first. Only a concrete colour overrides the tint.
                // The first capture rendered the whole widget — names, times and
                // scores — in system blue, which is the generic look the design
                // direction exists to reject, and which also destroyed the
                // partial marker's meaning by colouring everything around it.
                .foregroundStyle(Color.primary)
                // The small tile has one row and room to spare.
                .lineLimit(isCompact && isStacked == false ? 2 : 1)
                .multilineTextAlignment(.leading)
                // A spot name is user-authored and can be any length. Scaling
                // beats truncating here: "Bode…" identifies nothing, and the
                // spot name is the only thing that says WHICH window this is.
                .minimumScaleFactor(0.7)

            let line = isStacked
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0)) : AnyLayout(HStackLayout(spacing: 4))
            line {
                // AC6 RTL: `Text(_:style:)` and the interval formatter mirror
                // with the layout because they are text. No arrows, no manually
                // placed leading/trailing glyphs — the Live Activity learned
                // this the same way.
                Text(Self.when(ranked))
                    .font(.caption2)
                    .foregroundStyle(Color.secondary)
                    // Where the tile has one row there is height to spare, and
                    // a 12-hour time with its zone does not fit on one line.
                    .lineLimit(isCompact || dynamicTypeSize.isAccessibilitySize ? 2 : 1)
                    .multilineTextAlignment(.leading)
                    .minimumScaleFactor(isStacked ? 0.3 : 0.7)

                if isStacked == false { Spacer(minLength: 2) }

                score
            }
        }
        .padding(.vertical, 1)
    }

    /// AC5: a `.tideOnly` window renders the partial marker, never a bare
    /// score. A score computed without wind is not the same claim as a score
    /// computed with it, and on a surface with no room to explain, the marker
    /// is the entire disclosure.
    @ViewBuilder
    private var score: some View {
        HStack(spacing: 2) {
            Text(verbatim: "\(ranked.window.score)")
                .font(.caption.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(Color.primary)
            if ranked.window.confidence == .tideOnly {
                Text(verbatim: "*")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(WidgetPalette.warning)
                    .accessibilityLabel(Text("widget.partial.a11y", bundle: .main))
            }
        }
    }

    /// The day it starts, then the times as the app's own list writes them. Two
    /// days of windows with times alone leave today and tomorrow looking alike.
    /// A weekday and not "Today": an entry can stay up past midnight.
    static func when(
        _ ranked: RankedWindow, locale: Locale = .autoupdatingCurrent, device: TimeZone = .autoupdatingCurrent
    ) -> String {
        var day = Date.FormatStyle.dateTime.weekday(.abbreviated).locale(locale)
        day.timeZone = ranked.timeZone
        var time = Date.FormatStyle.dateTime.hour().minute().locale(locale)
        time.timeZone = ranked.timeZone
        let start = ranked.window.startAt
        return ranked.timeZone.naming(
            "\(start.formatted(day)) \(start.formatted(time))–\(ranked.window.endAt.formatted(time))",
            at: start, device: device
        )
    }
}

enum WidgetPalette {
    /// Resolved from the extension's OWN asset catalog — a Color by name that
    /// is not in this target renders as a system default and the marker
    /// silently loses its meaning.
    static let warning = Color("colorWarning")
    static let deep = Color("colorDeep")
}
