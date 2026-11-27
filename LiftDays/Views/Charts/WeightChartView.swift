//
//  WeightChartView.swift
//  LiftDays
//
//  Swift Charts weight-progress chart (the app's only SwiftUI). Embedded in UIKit via
//  `UIHostingConfiguration` in ProfileViewController. Values arrive already in display units.
//

import SwiftUI
import Charts

struct WeightPoint: Identifiable, Equatable {
    let date: Date
    let value: Double
    var id: Date { date }
}

struct WeightChartView: View {
    let points: [WeightPoint]
    let target: Double?
    let unit: String
    let accent: Color
    let targetColor: Color
    let secondaryText: Color

    @State private var selectedDate: Date?

    private var selectedPoint: WeightPoint? {
        guard let selectedDate else { return nil }
        return points.min { abs($0.date.timeIntervalSince(selectedDate)) < abs($1.date.timeIntervalSince(selectedDate)) }
    }

    /// Padded so both the data and the target line are always visible.
    private var yDomain: ClosedRange<Double> {
        let values = points.map(\.value) + (target.map { [$0] } ?? [])
        guard let low = values.min(), let high = values.max() else { return 0...100 }
        let padding = max((high - low) * 0.2, 1.5)
        return (low - padding)...(high + padding)
    }

    var body: some View {
        if points.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: "chart.xyaxis.line").font(.largeTitle).foregroundStyle(secondaryText)
                Text("Log your weight to see progress").font(.subheadline).foregroundStyle(secondaryText)
            }
            .frame(maxWidth: .infinity, minHeight: 220)
        } else {
            chart.frame(height: 240)
        }
    }

    private var chart: some View {
        Chart {
            ForEach(points) { point in
                AreaMark(x: .value("Date", point.date), yStart: .value("Base", yDomain.lowerBound), yEnd: .value("Weight", point.value))
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(LinearGradient(colors: [accent.opacity(0.28), accent.opacity(0.02)], startPoint: .top, endPoint: .bottom))
                LineMark(x: .value("Date", point.date), y: .value("Weight", point.value))
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(accent)
                    .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round))
                PointMark(x: .value("Date", point.date), y: .value("Weight", point.value))
                    .foregroundStyle(accent)
                    .symbolSize(points.count > 30 ? 12 : 36)
                    .accessibilityLabel(point.date.formatted(date: .abbreviated, time: .omitted))
                    .accessibilityValue("\(format(point.value)) \(unit)")
            }
            if let target {
                RuleMark(y: .value("Target", target))
                    .foregroundStyle(targetColor)
                    .lineStyle(StrokeStyle(lineWidth: 2, dash: [6, 5]))
                    .annotation(position: .top, alignment: .trailing) {
                        Text("Target \(format(target)) \(unit)")
                            .font(.caption2.bold())
                            .foregroundStyle(targetColor)
                    }
            }
            if let selectedPoint {
                RuleMark(x: .value("Selected", selectedPoint.date))
                    .foregroundStyle(secondaryText.opacity(0.4))
                    .annotation(position: .top, overflowResolution: .init(x: .fit(to: .chart), y: .disabled)) {
                        VStack(spacing: 2) {
                            Text("\(format(selectedPoint.value)) \(unit)").font(.caption.bold())
                            Text(selectedPoint.date.formatted(.dateTime.day().month(.abbreviated))).font(.caption2).foregroundStyle(secondaryText)
                        }
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8))
                    }
            }
        }
        .chartYScale(domain: yDomain)
        .chartXSelection(value: $selectedDate)
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                AxisGridLine().foregroundStyle(secondaryText.opacity(0.15))
                AxisValueLabel(format: .dateTime.day().month(.abbreviated)).foregroundStyle(secondaryText)
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { _ in
                AxisGridLine().foregroundStyle(secondaryText.opacity(0.15))
                AxisValueLabel().foregroundStyle(secondaryText)
            }
        }
    }

    private func format(_ value: Double) -> String { value.formatted(.number.precision(.fractionLength(0...1))) }
}
