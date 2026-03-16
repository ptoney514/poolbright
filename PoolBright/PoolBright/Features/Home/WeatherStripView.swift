import SwiftUI

/// Horizontal weather chips showing current conditions
struct WeatherStripView: View {
    let weather: WeatherSnapshot?
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        if let weather {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Theme.Spacing.xs) {
                    weatherChip(
                        emoji: uvEmoji(for: weather.uvIndex),
                        value: "\(weather.uvIndex)",
                        label: "UV"
                    )

                    weatherChip(
                        emoji: tempEmoji(for: weather.tempF),
                        value: "\(Int(weather.tempF))\u{00B0}",
                        label: "Temp"
                    )

                    if let rain = weather.rainLast7Days {
                        weatherChip(
                            emoji: "\u{1F327}\u{FE0F}",
                            value: String(format: "%.1f\"", rain),
                            label: "7d rain"
                        )
                    }

                    if let wind = weather.windSpeed {
                        weatherChip(
                            emoji: "\u{1F4A8}",
                            value: "\(Int(wind))",
                            label: "mph"
                        )
                    }
                }
                .padding(.horizontal, Theme.Spacing.xxs)
            }
        }
    }

    // MARK: - Chip

    private func weatherChip(emoji: String, value: String, label: String) -> some View {
        HStack(spacing: 6) {
            Text(emoji)
                .font(.system(size: 14))

            Text(value)
                .font(.system(size: 13, weight: .bold, design: .monospaced))
                .foregroundStyle(Theme.V7.textPrimary(colorScheme))

            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Theme.V7.textTertiary(colorScheme))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Theme.V7.cardBackground(colorScheme))
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.sm, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radii.sm, style: .continuous)
                .stroke(Theme.V7.cardBorder(colorScheme), lineWidth: 0.5)
        )
    }

    // MARK: - Emoji Helpers

    private func uvEmoji(for index: Int) -> String {
        switch index {
        case 0...2: "\u{2600}\u{FE0F}"
        case 3...5: "\u{1F324}\u{FE0F}"
        case 6...7: "\u{2600}\u{FE0F}"
        default: "\u{1F525}"
        }
    }

    private func tempEmoji(for tempF: Double) -> String {
        switch tempF {
        case ..<60: "\u{1F976}"
        case 60..<80: "\u{1F321}\u{FE0F}"
        case 80..<95: "\u{2600}\u{FE0F}"
        default: "\u{1F525}"
        }
    }
}
