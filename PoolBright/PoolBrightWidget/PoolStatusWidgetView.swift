import SwiftUI
import WidgetKit

// MARK: - Widget Colors (local copies — widget is a separate target)

private enum WidgetColors {
    static let poolTeal = Color(red: 10/255, green: 126/255, blue: 164/255)   // #0A7EA4
    static let accent = Color(red: 0/255, green: 201/255, blue: 167/255)      // #00C9A7
    static let success = Color(red: 39/255, green: 174/255, blue: 96/255)     // #27AE60
    static let warning = Color(red: 245/255, green: 166/255, blue: 35/255)    // #F5A623
    static let error = Color(red: 231/255, green: 76/255, blue: 60/255)       // #E74C3C
    static let background = Color(red: 240/255, green: 247/255, blue: 250/255) // #F0F7FA
    static let textPrimary = Color(red: 26/255, green: 43/255, blue: 60/255)  // #1A2B3C
    static let textSecondary = Color(red: 107/255, green: 130/255, blue: 153/255) // #6B8299
}

// MARK: - Status Helpers

private struct StatusInfo {
    let label: String
    let color: Color
    let icon: String

    init(rawValue: String) {
        switch rawValue {
        case "attention":
            label = "Attention"
            color = WidgetColors.warning
            icon = "exclamationmark.triangle.fill"
        case "urgent":
            label = "Urgent"
            color = WidgetColors.error
            icon = "xmark.octagon.fill"
        default:
            label = "Good"
            color = WidgetColors.success
            icon = "checkmark.circle.fill"
        }
    }
}

// MARK: - Widget View

struct PoolStatusWidgetView: View {
    @Environment(\.widgetFamily) var family
    var entry: PoolEntry

    private var statusInfo: StatusInfo {
        StatusInfo(rawValue: entry.status)
    }

    var body: some View {
        Group {
            switch family {
            case .systemSmall:
                smallWidget
            case .systemMedium:
                mediumWidget
            default:
                smallWidget
            }
        }
        .containerBackground(WidgetColors.background, for: .widget)
    }

    // MARK: - Small Widget

    private var smallWidget: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(entry.poolName)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(WidgetColors.textPrimary)
                .lineLimit(1)

            statusBadge

            Spacer()

            if let fc = entry.lastFC {
                readingRow(label: "FC", value: String(format: "%.1f", fc))
            }
            if let ph = entry.lastPH {
                readingRow(label: "pH", value: String(format: "%.1f", ph))
            }

            Spacer()

            lastTestedText
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(2)
    }

    // MARK: - Medium Widget

    private var mediumWidget: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(entry.poolName)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(WidgetColors.textPrimary)
                    .lineLimit(1)

                statusBadge

                Spacer()

                lastTestedText
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 8) {
                if let fc = entry.lastFC {
                    readingCard(label: "Free Chlorine", value: String(format: "%.1f", fc), unit: "ppm")
                }
                if let ph = entry.lastPH {
                    readingCard(label: "pH", value: String(format: "%.1f", ph), unit: "")
                }
            }
        }
        .padding(2)
    }

    // MARK: - Components

    private var statusBadge: some View {
        HStack(spacing: 4) {
            Image(systemName: statusInfo.icon)
                .font(.system(size: 10))
            Text(statusInfo.label)
                .font(.system(size: 11, weight: .semibold))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(statusInfo.color, in: Capsule())
    }

    private func readingRow(label: String, value: String) -> some View {
        HStack(spacing: 4) {
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(WidgetColors.textSecondary)
            Text(value)
                .font(.system(size: 15, weight: .bold, design: .monospaced))
                .foregroundStyle(WidgetColors.textPrimary)
        }
    }

    private func readingCard(label: String, value: String, unit: String) -> some View {
        VStack(alignment: .trailing, spacing: 2) {
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(WidgetColors.textSecondary)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(.system(size: 22, weight: .bold, design: .monospaced))
                    .foregroundStyle(WidgetColors.textPrimary)
                if !unit.isEmpty {
                    Text(unit)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(WidgetColors.textSecondary)
                }
            }
        }
    }

    private var lastTestedText: some View {
        Group {
            if let tested = entry.lastTestedDate {
                let days = Calendar.current.dateComponents([.day], from: tested, to: Date()).day ?? 0
                Text(days == 0 ? "Tested today" : "Tested \(days)d ago")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(WidgetColors.textSecondary)
            } else {
                Text("No tests yet")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(WidgetColors.textSecondary)
            }
        }
    }
}
