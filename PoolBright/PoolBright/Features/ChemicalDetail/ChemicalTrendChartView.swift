import SwiftUI

/// Canvas-drawn line chart showing chemical reading trends over time.
/// Includes a green target range band, color-coded data points, area gradient fill,
/// and time-period filter tabs.
struct ChemicalTrendChartView: View {
    let data: [(date: Date, value: Double)]
    let idealRange: ClosedRange<Double>
    let chemicalType: ChemicalType

    @State private var selectedPeriod: TimePeriod = .month
    @Environment(\.colorScheme) private var colorScheme

    private let chartHeight: CGFloat = 200
    private let chartPadding = EdgeInsets(top: 12, leading: 40, bottom: 28, trailing: 16)

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            // Time filter tabs
            timeFilterTabs

            // Chart
            if filteredData.count >= 2 {
                chartCanvas
                    .frame(height: chartHeight + chartPadding.top + chartPadding.bottom)
            } else {
                emptyState
            }
        }
        .v7Card()
    }

    // MARK: - Time Filter Tabs

    private var timeFilterTabs: some View {
        HStack(spacing: 0) {
            ForEach(TimePeriod.allCases) { period in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        selectedPeriod = period
                    }
                } label: {
                    Text(period.label)
                        .font(.system(size: 12, weight: period == selectedPeriod ? .semibold : .regular))
                        .foregroundStyle(
                            period == selectedPeriod
                                ? Theme.V7.textPrimary(colorScheme)
                                : Theme.V7.textTertiary(colorScheme)
                        )
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            period == selectedPeriod
                                ? Color.white.opacity(0.06)
                                : Color.clear
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Chart Canvas

    private var chartCanvas: some View {
        Canvas { context, size in
            let drawArea = CGRect(
                x: chartPadding.leading,
                y: chartPadding.top,
                width: size.width - chartPadding.leading - chartPadding.trailing,
                height: chartHeight
            )

            guard !filteredData.isEmpty else { return }

            let yMin = min(idealRange.lowerBound, filteredData.map(\.value).min()!) - yPadding
            let yMax = max(idealRange.upperBound, filteredData.map(\.value).max()!) + yPadding

            let dateMin = filteredData.first!.date.timeIntervalSince1970
            let dateMax = filteredData.last!.date.timeIntervalSince1970
            let dateSpan = max(dateMax - dateMin, 1)

            func xPos(_ date: Date) -> CGFloat {
                let fraction = (date.timeIntervalSince1970 - dateMin) / dateSpan
                return drawArea.minX + CGFloat(fraction) * drawArea.width
            }

            func yPos(_ value: Double) -> CGFloat {
                let fraction = (value - yMin) / (yMax - yMin)
                return drawArea.maxY - CGFloat(fraction) * drawArea.height
            }

            // Target range band
            let bandTop = yPos(idealRange.upperBound)
            let bandBottom = yPos(idealRange.lowerBound)
            let bandRect = CGRect(
                x: drawArea.minX,
                y: bandTop,
                width: drawArea.width,
                height: bandBottom - bandTop
            )
            context.fill(
                Path(bandRect),
                with: .color(Theme.V7.green.opacity(0.08))
            )

            // Dashed boundaries for the target range
            let dashStyle = StrokeStyle(lineWidth: 1, dash: [4, 4])
            var topBoundary = Path()
            topBoundary.move(to: CGPoint(x: drawArea.minX, y: bandTop))
            topBoundary.addLine(to: CGPoint(x: drawArea.maxX, y: bandTop))
            context.stroke(topBoundary, with: .color(Theme.V7.green.opacity(0.25)), style: dashStyle)

            var bottomBoundary = Path()
            bottomBoundary.move(to: CGPoint(x: drawArea.minX, y: bandBottom))
            bottomBoundary.addLine(to: CGPoint(x: drawArea.maxX, y: bandBottom))
            context.stroke(bottomBoundary, with: .color(Theme.V7.green.opacity(0.25)), style: dashStyle)

            // Data line path
            var linePath = Path()
            var areaPath = Path()

            for (index, point) in filteredData.enumerated() {
                let x = xPos(point.date)
                let y = yPos(point.value)

                if index == 0 {
                    linePath.move(to: CGPoint(x: x, y: y))
                    areaPath.move(to: CGPoint(x: x, y: drawArea.maxY))
                    areaPath.addLine(to: CGPoint(x: x, y: y))
                } else {
                    linePath.addLine(to: CGPoint(x: x, y: y))
                    areaPath.addLine(to: CGPoint(x: x, y: y))
                }
            }

            // Close area path
            if let last = filteredData.last {
                areaPath.addLine(to: CGPoint(x: xPos(last.date), y: drawArea.maxY))
                areaPath.closeSubpath()
            }

            // Area gradient fill
            let areaGradient = Gradient(colors: [
                Theme.V7.blue.opacity(0.15),
                Theme.V7.blue.opacity(0.02)
            ])
            context.fill(
                areaPath,
                with: .linearGradient(
                    areaGradient,
                    startPoint: CGPoint(x: drawArea.midX, y: drawArea.minY),
                    endPoint: CGPoint(x: drawArea.midX, y: drawArea.maxY)
                )
            )

            // Line stroke
            context.stroke(
                linePath,
                with: .color(Theme.V7.blue),
                lineWidth: 2
            )

            // Data point dots
            for point in filteredData {
                let x = xPos(point.date)
                let y = yPos(point.value)
                let inRange = idealRange.contains(point.value)
                let dotColor = inRange ? Theme.V7.green : Theme.V7.amber

                let dotRect = CGRect(x: x - 4, y: y - 4, width: 8, height: 8)
                context.fill(Path(ellipseIn: dotRect), with: .color(dotColor))

                let innerRect = CGRect(x: x - 2, y: y - 2, width: 4, height: 4)
                context.fill(Path(ellipseIn: innerRect), with: .color(Theme.V7.cardBackground(colorScheme)))
            }

            // Y-axis labels
            let ySteps = computeYSteps(yMin: yMin, yMax: yMax)
            for step in ySteps {
                let y = yPos(step)
                let text = Text(formatYLabel(step))
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.V7.textTertiary(colorScheme))
                context.draw(
                    context.resolve(text),
                    at: CGPoint(x: chartPadding.leading - 6, y: y),
                    anchor: .trailing
                )
            }

            // X-axis date labels
            let xLabelCount = min(filteredData.count, 5)
            let step = max(filteredData.count / xLabelCount, 1)
            for i in stride(from: 0, to: filteredData.count, by: step) {
                let point = filteredData[i]
                let x = xPos(point.date)
                let dateText = Text(point.date.formatted(.dateTime.month(.abbreviated).day()))
                    .font(.system(size: 9))
                    .foregroundStyle(Theme.V7.textTertiary(colorScheme))
                context.draw(
                    context.resolve(dateText),
                    at: CGPoint(x: x, y: drawArea.maxY + 14),
                    anchor: .center
                )
            }
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: Theme.Spacing.xs) {
            Image(systemName: "chart.line.uptrend.xyaxis")
                .font(.system(size: 28))
                .foregroundStyle(Theme.V7.textTertiary(colorScheme))

            Text("Not enough data for a chart")
                .font(.system(size: 13))
                .foregroundStyle(Theme.V7.textTertiary(colorScheme))
        }
        .frame(maxWidth: .infinity)
        .frame(height: 120)
    }

    // MARK: - Helpers

    private var filteredData: [(date: Date, value: Double)] {
        let cutoff = selectedPeriod.cutoffDate
        return data.filter { $0.date >= cutoff }
    }

    private var yPadding: Double {
        let range = idealRange.upperBound - idealRange.lowerBound
        return range * 0.2
    }

    private func computeYSteps(yMin: Double, yMax: Double) -> [Double] {
        let range = yMax - yMin
        let targetSteps = 4
        let roughStep = range / Double(targetSteps)
        let magnitude = pow(10, floor(log10(roughStep)))
        let normalized = roughStep / magnitude
        let step: Double
        if normalized <= 1 { step = magnitude }
        else if normalized <= 2 { step = 2 * magnitude }
        else if normalized <= 5 { step = 5 * magnitude }
        else { step = 10 * magnitude }

        var result: [Double] = []
        var current = (yMin / step).rounded(.up) * step
        while current <= yMax {
            result.append(current)
            current += step
        }
        return result
    }

    private func formatYLabel(_ value: Double) -> String {
        if chemicalType == .ph {
            return String(format: "%.1f", value)
        }
        if value == value.rounded() {
            return String(format: "%.0f", value)
        }
        return String(format: "%.1f", value)
    }
}

// MARK: - Time Period

private enum TimePeriod: String, CaseIterable, Identifiable {
    case week, month, threeMonth, year

    var id: String { rawValue }

    var label: String {
        switch self {
        case .week: "Week"
        case .month: "Month"
        case .threeMonth: "3 Mo"
        case .year: "Year"
        }
    }

    var cutoffDate: Date {
        let calendar = Calendar.current
        switch self {
        case .week: return calendar.date(byAdding: .day, value: -7, to: Date())!
        case .month: return calendar.date(byAdding: .month, value: -1, to: Date())!
        case .threeMonth: return calendar.date(byAdding: .month, value: -3, to: Date())!
        case .year: return calendar.date(byAdding: .year, value: -1, to: Date())!
        }
    }
}

#Preview {
    let now = Date()
    let sampleData: [(date: Date, value: Double)] = (0..<14).map { i in
        let date = Calendar.current.date(byAdding: .day, value: -13 + i, to: now)!
        let value = Double.random(in: 1.5...5.0)
        return (date: date, value: value)
    }

    ZStack {
        Theme.V7.background(.dark).ignoresSafeArea()

        ChemicalTrendChartView(
            data: sampleData,
            idealRange: 2.0...4.0,
            chemicalType: .fc
        )
        .padding()
    }
}
