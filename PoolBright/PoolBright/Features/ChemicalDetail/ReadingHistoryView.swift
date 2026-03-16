import SwiftUI

/// Past readings list with mini range bars showing where each value falls
/// relative to the chemical's ideal range.
struct ReadingHistoryView: View {
    let readings: [(date: Date, value: Double)]
    let idealRange: ClosedRange<Double>
    let chemicalType: ChemicalType
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Reading History")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.V7.textPrimary(colorScheme))

            if readings.isEmpty {
                emptyState
            } else {
                LazyVStack(spacing: Theme.Spacing.xs) {
                    ForEach(Array(readings.enumerated()), id: \.offset) { _, reading in
                        readingRow(date: reading.date, value: reading.value)
                    }
                }
            }
        }
        .v7Card()
    }

    // MARK: - Reading Row

    @ViewBuilder
    private func readingRow(date: Date, value: Double) -> some View {
        HStack(spacing: Theme.Spacing.sm) {
            // Date
            VStack(alignment: .leading, spacing: 1) {
                Text(date.formatted(.dateTime.month(.abbreviated).day()))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Theme.V7.textSecondary(colorScheme))

                Text(date.formatted(.dateTime.hour().minute()))
                    .font(.system(size: 10, weight: .regular))
                    .foregroundStyle(Theme.V7.textTertiary(colorScheme))
            }
            .frame(width: 56, alignment: .leading)

            // Value
            Text(formattedValue(value))
                .font(.system(size: 15, weight: .bold, design: .monospaced))
                .foregroundStyle(valueColor(for: value))
                .frame(width: 48, alignment: .trailing)

            // Mini range bar
            miniRangeBar(value: value)
        }
        .padding(.vertical, 4)
    }

    // MARK: - Mini Range Bar

    @ViewBuilder
    private func miniRangeBar(value: Double) -> some View {
        GeometryReader { geo in
            let width = geo.size.width
            let height: CGFloat = 6

            ZStack(alignment: .leading) {
                // Full bar background
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(Color.white.opacity(0.06))
                    .frame(height: height)

                // Target range indicator
                let rangeStart = positionForValue(idealRange.lowerBound, in: width)
                let rangeEnd = positionForValue(idealRange.upperBound, in: width)
                let rangeWidth = max(rangeEnd - rangeStart, 2)

                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(Theme.V7.green.opacity(0.2))
                    .frame(width: rangeWidth, height: height)
                    .offset(x: rangeStart)

                // Value position dot
                let dotX = positionForValue(value, in: width)
                Circle()
                    .fill(valueColor(for: value))
                    .frame(width: 8, height: 8)
                    .offset(x: dotX - 4)
            }
            .frame(height: height)
            .frame(maxHeight: .infinity, alignment: .center)
        }
        .frame(height: 20)
    }

    // MARK: - Empty State

    private var emptyState: some View {
        Text("No readings recorded yet")
            .font(.system(size: 13))
            .foregroundStyle(Theme.V7.textTertiary(colorScheme))
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.vertical, Theme.Spacing.lg)
    }

    // MARK: - Helpers

    /// Maps a chemical value to an x position within the given width.
    /// Extends the display range beyond the ideal range for context.
    private func positionForValue(_ value: Double, in width: CGFloat) -> CGFloat {
        let rangeSpan = idealRange.upperBound - idealRange.lowerBound
        let displayMin = idealRange.lowerBound - rangeSpan * 0.5
        let displayMax = idealRange.upperBound + rangeSpan * 0.5
        let fraction = (value - displayMin) / (displayMax - displayMin)
        let clamped = min(max(fraction, 0), 1)
        return CGFloat(clamped) * width
    }

    private func valueColor(for value: Double) -> Color {
        if idealRange.contains(value) {
            return Theme.V7.green
        }
        let distance = value < idealRange.lowerBound
            ? idealRange.lowerBound - value
            : value - idealRange.upperBound
        let rangeSpan = idealRange.upperBound - idealRange.lowerBound
        if distance > rangeSpan * 0.5 {
            return Theme.V7.red
        }
        return Theme.V7.amber
    }

    private func formattedValue(_ value: Double) -> String {
        value.chemValue
    }
}

#Preview {
    let now = Date()
    let sampleReadings: [(date: Date, value: Double)] = [
        (Calendar.current.date(byAdding: .day, value: 0, to: now)!, 3.5),
        (Calendar.current.date(byAdding: .day, value: -1, to: now)!, 2.0),
        (Calendar.current.date(byAdding: .day, value: -3, to: now)!, 5.5),
        (Calendar.current.date(byAdding: .day, value: -5, to: now)!, 1.0),
        (Calendar.current.date(byAdding: .day, value: -7, to: now)!, 4.0),
    ]

    ZStack {
        Theme.V7.background(.dark).ignoresSafeArea()

        ReadingHistoryView(
            readings: sampleReadings,
            idealRange: 2.0...4.0,
            chemicalType: .fc
        )
        .padding()
    }
}
