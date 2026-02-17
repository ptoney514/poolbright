import SwiftUI

struct ChemicalValueCell: View {
    let label: String
    let value: String
    var unit: String = ""
    var status: PoolStatus?
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
            Text(label)
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))

            HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.xxxs) {
                Text(value)
                    .font(Theme.Typography.monoMedium)
                    .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

                if !unit.isEmpty {
                    Text(unit)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                }
            }

            if let status {
                RoundedRectangle(cornerRadius: Theme.Radii.xs)
                    .fill(status.color)
                    .frame(height: 3)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.sm)
        .adaptiveCardStyle(colorScheme)
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.md) {
        ChemicalValueCell(label: "Free Chlorine", value: "5.0", unit: "ppm", status: .good)
        ChemicalValueCell(label: "pH", value: "7.4", unit: "", status: .good)
        ChemicalValueCell(label: "TA", value: "90", unit: "ppm", status: .attention)
        ChemicalValueCell(label: "CYA", value: "40")
    }
    .padding()
    .background(Theme.Colors.background)
}
