import SwiftUI

/// Full-width weather impact card replacing the old horizontal emoji chips
struct WeatherStripView: View {
    let weather: WeatherSnapshot?
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack {
                Text("Weather Impact")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

                Spacer()

                if weather != nil {
                    Text("Live")
                        .font(Theme.Typography.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.Colors.poolTeal)
                        .padding(.horizontal, Theme.Spacing.xs)
                        .padding(.vertical, Theme.Spacing.xxxs)
                        .background(Theme.Colors.poolTeal.opacity(0.12), in: Capsule())
                }
            }

            if let weather {
                HStack(alignment: .center, spacing: Theme.Spacing.md) {
                    Image(systemName: weatherSymbol(for: weather))
                        .font(.system(size: 32, weight: .medium))
                        .foregroundStyle(Theme.Colors.poolTeal)
                        .symbolEffect(
                            .pulse,
                            options: .repeating,
                            isActive: !reduceMotion
                        )
                        .frame(width: 44)

                    VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                        Text("\(Int(weather.tempF.rounded()))\u{00B0}F")
                            .font(Theme.Typography.title3)
                            .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

                        HStack(spacing: Theme.Spacing.sm) {
                            Label("UV \(weather.uvIndex)", systemImage: "sun.max.fill")
                                .font(Theme.Typography.caption)
                                .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))

                            Label("\(Int(weather.humidity.rounded()))%", systemImage: "humidity.fill")
                                .font(Theme.Typography.caption)
                                .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))

                            if let wind = weather.windSpeed {
                                Label("\(Int(wind)) mph", systemImage: "wind")
                                    .font(Theme.Typography.caption)
                                    .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                            }
                        }
                    }

                    Spacer(minLength: 0)
                }
            } else {
                HStack(spacing: Theme.Spacing.sm) {
                    Image(systemName: "cloud.fill")
                        .font(.system(size: 24))
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))

                    Text("Weather data unavailable. Add a location to your pool for live conditions.")
                        .font(Theme.Typography.footnote)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                }
            }
        }
        .padding(Theme.Spacing.md)
        .adaptiveCardStyle(colorScheme)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Weather impact")
        .accessibilityValue(weatherAccessibilityValue)
    }

    // MARK: - Weather Symbol

    private func weatherSymbol(for snapshot: WeatherSnapshot) -> String {
        if snapshot.uvIndex >= 8 {
            return "sun.max.fill"
        }
        if let rain = snapshot.rainLast7Days, rain > 0.5 {
            return "cloud.rain.fill"
        }
        if let wind = snapshot.windSpeed, wind > 20 {
            return "wind"
        }
        if snapshot.tempF > 90 {
            return "thermometer.sun.fill"
        }
        if snapshot.humidity > 80 {
            return "humidity.fill"
        }
        return "sun.max.fill"
    }

    private var weatherAccessibilityValue: String {
        guard let weather else {
            return "Weather data unavailable"
        }
        return "\(Int(weather.tempF.rounded())) degrees. UV index \(weather.uvIndex). Humidity \(Int(weather.humidity.rounded())) percent."
    }
}
