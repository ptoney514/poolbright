import SwiftUI

struct ChemicalSummaryView: View {
    let pool: Pool?
    let onChemicalTap: (ChemicalType) -> Void
    @Environment(\.colorScheme) private var colorScheme

    private var latestReading: Reading? {
        pool?.latestReading
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Theme.Spacing.sm) {
                chemicalPill(
                    type: .fc,
                    label: "FC",
                    value: latestReading?.fc,
                    unit: "ppm",
                    status: fcStatus(latestReading?.fc)
                )

                chemicalPill(
                    type: .ph,
                    label: "pH",
                    value: latestReading?.ph,
                    unit: "",
                    status: phStatus(latestReading?.ph)
                )

                chemicalPill(
                    type: .alk,
                    label: "TA",
                    value: latestReading?.ta,
                    unit: "ppm",
                    status: taStatus(latestReading?.ta)
                )

                chemicalPill(
                    type: .cya,
                    label: "CYA",
                    value: latestReading?.cya,
                    unit: "ppm",
                    status: cyaStatus(latestReading?.cya)
                )
            }
            .padding(.horizontal, Theme.Spacing.xxs)
        }
    }

    // MARK: - Pill View

    private func chemicalPill(
        type: ChemicalType,
        label: String,
        value: Double?,
        unit: String,
        status: ChemPillStatus
    ) -> some View {
        Button {
            onChemicalTap(type)
        } label: {
            HStack(spacing: Theme.Spacing.xs) {
                Circle()
                    .fill(status.color)
                    .frame(width: 8, height: 8)

                Text(label)
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))

                if let value {
                    Text(value.chemValue)
                        .font(Theme.Typography.monoMedium)
                        .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

                    if !unit.isEmpty {
                        Text(unit)
                            .font(Theme.Typography.caption)
                            .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                    }
                } else {
                    Text("---")
                        .font(Theme.Typography.monoMedium)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                }
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, Theme.Spacing.sm)
            .background(.ultraThinMaterial, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(value != nil ? "\(value!.chemValue) \(unit), \(status.accessibilityLabel)" : "No data")
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Shows \(label) detail")
    }

    // MARK: - Status Logic

    private func fcStatus(_ value: Double?) -> ChemPillStatus {
        guard let value else { return .noData }
        switch value {
        case 2...7: return .inRange
        case 1..<2, 7..<10: return .warning
        default: return .critical
        }
    }

    private func phStatus(_ value: Double?) -> ChemPillStatus {
        guard let value else { return .noData }
        switch value {
        case 7.2...7.6: return .inRange
        case 7.0..<7.2, 7.6..<7.8: return .warning
        default: return .critical
        }
    }

    private func taStatus(_ value: Double?) -> ChemPillStatus {
        guard let value else { return .noData }
        switch value {
        case 80...120: return .inRange
        case 60..<80, 120..<150: return .warning
        default: return .critical
        }
    }

    private func cyaStatus(_ value: Double?) -> ChemPillStatus {
        guard let value else { return .noData }
        switch value {
        case 30...50: return .inRange
        case 20..<30, 50..<70: return .warning
        default: return .critical
        }
    }
}

// MARK: - ChemPillStatus

private enum ChemPillStatus {
    case inRange, warning, critical, noData

    var color: Color {
        switch self {
        case .inRange: Theme.Colors.success
        case .warning: Theme.Colors.warning
        case .critical: Theme.Colors.error
        case .noData: Theme.Colors.textSecondary
        }
    }

    var accessibilityLabel: String {
        switch self {
        case .inRange: "in range"
        case .warning: "needs attention"
        case .critical: "critical"
        case .noData: "no data"
        }
    }
}
