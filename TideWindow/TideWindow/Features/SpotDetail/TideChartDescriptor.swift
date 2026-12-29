//
//  TideChartDescriptor.swift
//  TideWindow
//
//  DP-7: the tide curve ships a chart descriptor, not an image label. VoiceOver
//  uses it to play the curve as sound and to read single points.
//

import SwiftUI

struct TideChartDescriptor: AXChartDescriptorRepresentable {
    let title: String
    let curve: [CurvePoint]
    let bracketing: [TideExtreme]
    let timeZoneIdentifier: String?

    func makeChartDescriptor() -> AXChartDescriptor {
        let start = curve.first?.time ?? .distantPast
        let heights = curve.map(\.heightMeters)
        let zone = timeZoneIdentifier

        let time = AXNumericDataAxisDescriptor(
            title: String(localized: "tide_chart.time"),
            range: 0...max(curve.last?.time.timeIntervalSince(start) ?? 0, 1),
            gridlinePositions: []
        ) { seconds in
            // The chart crosses midnight, so the time alone is not enough.
            TideCurveCanvas.time(
                start.addingTimeInterval(seconds), zone: zone,
                style: .dateTime.weekday(.wide).hour().minute()
            )
        }
        let low = heights.min() ?? 0
        let height = AXNumericDataAxisDescriptor(
            title: spokenHeight(nil), range: low...max(heights.max() ?? 0, low + 0.1), gridlinePositions: []
        ) { metres in
            MeasurementText(value: String(format: "%.1f", metres), unit: "m").accessibilityDescription
        }

        return AXChartDescriptor(
            title: title,
            // The two tides drawn on the curve with their times.
            summary: bracketing.map { tide in
                let name = tide.kind == .high
                    ? String(localized: "tide_chart.high") : String(localized: "tide_chart.low")
                return "\(name), \(spokenHeight(tide))"
            }.joined(separator: ". "),
            xAxis: time,
            yAxis: height,
            series: [AXDataSeriesDescriptor(
                name: title, isContinuous: true,
                dataPoints: curve.map {
                    AXDataPoint(x: $0.time.timeIntervalSince(start), y: $0.heightMeters)
                }
            )]
        )
    }

    /// "1.1 metres above MLLW, predicted, at 17:54", or only the unit and datum
    /// to name the axis.
    private func spokenHeight(_ tide: TideExtreme?) -> String {
        MeasurementText(
            value: tide.map { String(format: "%.1f", $0.heightMeters) } ?? "",
            unit: "m", datum: bracketing.first?.datum,
            predictedFor: tide?.timestamp, timeZoneIdentifier: timeZoneIdentifier
        ).accessibilityDescription.trimmingCharacters(in: .whitespaces)
    }
}
