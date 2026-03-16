import SwiftUI

/// 3-column stats grid displaying Average, High, and Low values
/// for a chemical's historical readings.
struct ChemicalStatsRowView: View {
    let average: Double
    let high: Double
    let low: Double
    let chemicalType: ChemicalType
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack(spacing: Theme.V7.gridGap) {
            statBox(label: "AVG", value: average)
            statBox(label: "HIGH", value: high)
            statBox(label: "LOW", value: low)
        }
    }

    @ViewBuilder
    private func statBox(label: String, value: Double) -> some View {
        VStack(spacing: Theme.Spacing.xxs) {
            Text(formattedValue(value))
                .font(.system(size: 20, weight: .bold, design: .monospaced))
                .foregroundStyle(Theme.V7.textPrimary(colorScheme))

            Text(label)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(Theme.V7.textTertiary(colorScheme))
                .tracking(0.8)
        }
        .frame(maxWidth: .infinity)
        .v7Card()
    }

    private func formattedValue(_ value: Double) -> String {
        if chemicalType == .ph {
            return String(format: "%.1f", value)
        }
        return value.chemValue
    }
}

#Preview {
    ZStack {
        Theme.V7.background(.dark).ignoresSafeArea()

        ChemicalStatsRowView(
            average: 3.2,
            high: 5.0,
            low: 1.5,
            chemicalType: .fc
        )
        .padding()
    }
}
