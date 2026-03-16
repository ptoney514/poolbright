import SwiftUI

/// Large value display at the top of the Chemical Detail screen.
/// Shows chemical name, current value (color-coded), status badge, and target range.
struct ChemicalDetailHeroView: View {
    let chemicalType: ChemicalType
    let currentValue: Double?
    let evaluationLevel: EvaluationLevel?
    let statusText: String
    let targetRangeText: String
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(spacing: Theme.Spacing.sm) {
            // Chemical name — uppercase, small
            Text(chemicalType.displayName.uppercased())
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Theme.V7.textSecondary(colorScheme))
                .tracking(1.2)

            // Large value + unit
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(valueText)
                    .font(Theme.V7.heroValueFont)
                    .foregroundStyle(valueColor)

                if !chemicalType.unit.isEmpty {
                    Text(chemicalType.unit)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Theme.V7.textTertiary(colorScheme))
                }
            }

            // Status badge
            HStack(spacing: 6) {
                Circle()
                    .fill(dotColor)
                    .frame(width: 8, height: 8)

                Text(statusText)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(dotColor)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(dotColor.opacity(0.12))
            .clipShape(Capsule())

            // Target range
            Text("Target: \(targetRangeText)")
                .font(.system(size: 12, weight: .regular))
                .foregroundStyle(Theme.V7.textTertiary(colorScheme))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Theme.Spacing.lg)
    }

    // MARK: - Computed

    private var valueText: String {
        guard let currentValue else { return "--" }
        return currentValue.chemValue
    }

    private var valueColor: Color {
        guard let evaluationLevel else { return Theme.V7.textTertiary(colorScheme) }
        switch evaluationLevel {
        case .ok: return Theme.V7.green
        case .warn: return Theme.V7.amber
        case .crit: return Theme.V7.red
        }
    }

    private var dotColor: Color {
        guard let evaluationLevel else { return Theme.V7.textTertiary(colorScheme) }
        switch evaluationLevel {
        case .ok: return Theme.V7.green
        case .warn: return Theme.V7.amber
        case .crit: return Theme.V7.red
        }
    }
}

#Preview {
    ZStack {
        Theme.V7.background(.dark).ignoresSafeArea()

        VStack(spacing: 32) {
            ChemicalDetailHeroView(
                chemicalType: .fc,
                currentValue: 4.0,
                evaluationLevel: .ok,
                statusText: "In range",
                targetRangeText: "2 – 4 ppm"
            )

            ChemicalDetailHeroView(
                chemicalType: .ph,
                currentValue: 7.9,
                evaluationLevel: .warn,
                statusText: "Attention",
                targetRangeText: "7.2 – 7.6"
            )

            ChemicalDetailHeroView(
                chemicalType: .alk,
                currentValue: nil,
                evaluationLevel: nil,
                statusText: "No data",
                targetRangeText: "80 – 120 ppm"
            )
        }
    }
}
