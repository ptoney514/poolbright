import SwiftUI
import Charts

/// Displays historical trends for a chemical reading over time using Swift Charts.
struct TrendChartView: View {
    let readings: [Reading]
    let metric: ChartMetric
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text(metric.label)
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

            if dataPoints.isEmpty {
                noDataView
            } else {
                chart
            }
        }
        .padding(Theme.Spacing.md)
        .adaptiveCardStyle(colorScheme)
    }

    // MARK: - Chart

    private var chart: some View {
        Chart(dataPoints) { point in
            // Area fill under the line -- teal gradient to transparent
            AreaMark(
                x: .value("Date", point.date),
                y: .value(metric.label, point.value)
            )
            .foregroundStyle(
                LinearGradient(
                    colors: [Theme.Colors.poolTeal.opacity(0.25), Theme.Colors.poolTeal.opacity(0.02)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .interpolationMethod(.catmullRom)

            LineMark(
                x: .value("Date", point.date),
                y: .value(metric.label, point.value)
            )
            .foregroundStyle(Theme.Colors.poolTeal)
            .interpolationMethod(.catmullRom)
            .lineStyle(StrokeStyle(lineWidth: 2.5))

            PointMark(
                x: .value("Date", point.date),
                y: .value(metric.label, point.value)
            )
            .foregroundStyle(Theme.Colors.poolTeal)
            .symbolSize(30)

            // Ideal range area
            if let range = metric.idealRange {
                RuleMark(y: .value("Min", range.lowerBound))
                    .foregroundStyle(Theme.Colors.success.opacity(0.3))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                RuleMark(y: .value("Max", range.upperBound))
                    .foregroundStyle(Theme.Colors.success.opacity(0.3))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
            }
        }
        .chartYAxisLabel(metric.unit)
        .chartXAxis {
            AxisMarks(values: .stride(by: .day)) { _ in
                AxisGridLine()
                AxisValueLabel(format: .dateTime.month(.abbreviated).day())
            }
        }
        .frame(height: 200)
    }

    // MARK: - No Data

    private var noDataView: some View {
        Text("Not enough data points yet")
            .font(Theme.Typography.subheadline)
            .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
            .frame(maxWidth: .infinity, minHeight: 100)
    }

    // MARK: - Data Extraction

    private var dataPoints: [ChartDataPoint] {
        readings
            .sorted { $0.createdAt < $1.createdAt }
            .compactMap { reading in
                guard let value = metric.extractor(reading) else { return nil }
                return ChartDataPoint(date: reading.createdAt, value: value)
            }
    }
}

// MARK: - Supporting Types

struct ChartDataPoint: Identifiable {
    let id = UUID()
    let date: Date
    let value: Double
}

enum ChartMetric: String, CaseIterable, Identifiable {
    case fc
    case ph
    case ta
    case cya

    var id: String { rawValue }

    var label: String {
        switch self {
        case .fc: "Free Chlorine"
        case .ph: "pH"
        case .ta: "Total Alkalinity"
        case .cya: "CYA / Stabilizer"
        }
    }

    var unit: String {
        switch self {
        case .fc: "ppm"
        case .ph: ""
        case .ta: "ppm"
        case .cya: "ppm"
        }
    }

    var idealRange: ClosedRange<Double>? {
        switch self {
        case .fc: 2.0...4.0
        case .ph: 7.2...7.6
        case .ta: 80.0...120.0
        case .cya: 30.0...50.0
        }
    }

    var extractor: (Reading) -> Double? {
        switch self {
        case .fc: { $0.fc }
        case .ph: { $0.ph }
        case .ta: { $0.ta }
        case .cya: { $0.cya }
        }
    }
}
