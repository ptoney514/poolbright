import Foundation
import WeatherKit
import CoreLocation

struct WeatherConditions {
    let tempF: Double
    let humidity: Double
    let condition: WeatherConditionType
    let uvIndex: Int
}

enum WeatherConditionType {
    case clear
    case cloudy
    case rain
    case drizzle
    case heavyRain
    case snow
    case thunderstorm
    case foggy
    case windy
    case other(String)

    var displayName: String {
        switch self {
        case .clear: "Clear"
        case .cloudy: "Cloudy"
        case .rain: "Rain"
        case .drizzle: "Drizzle"
        case .heavyRain: "Heavy Rain"
        case .snow: "Snow"
        case .thunderstorm: "Thunderstorm"
        case .foggy: "Foggy"
        case .windy: "Windy"
        case .other(let name): name
        }
    }

    var isRainy: Bool {
        switch self {
        case .rain, .drizzle, .heavyRain: true
        default: false
        }
    }

    init(from weatherCondition: WeatherKit.WeatherCondition) {
        switch weatherCondition {
        case .clear, .mostlyClear, .hot:
            self = .clear
        case .cloudy, .mostlyCloudy, .partlyCloudy:
            self = .cloudy
        case .rain:
            self = .rain
        case .drizzle:
            self = .drizzle
        case .heavyRain:
            self = .heavyRain
        case .snow, .heavySnow, .flurries, .sleet, .freezingRain, .freezingDrizzle, .wintryMix, .blizzard:
            self = .snow
        case .thunderstorms, .tropicalStorm, .hurricane, .isolatedThunderstorms, .scatteredThunderstorms, .strongStorms:
            self = .thunderstorm
        case .foggy, .haze, .smoky:
            self = .foggy
        case .windy, .breezy:
            self = .windy
        default:
            self = .other(String(describing: weatherCondition))
        }
    }
}

@MainActor
@Observable
final class WeatherService {

    static let shared = WeatherService()

    var currentConditions: WeatherConditions?
    var lastError: String?
    var isLoading = false

    private let service = WeatherKit.WeatherService.shared

    private init() {}

    func fetchWeather(latitude: Double, longitude: Double) async {
        isLoading = true
        defer { isLoading = false }

        let location = CLLocation(latitude: latitude, longitude: longitude)
        do {
            let weather = try await service.weather(for: location, including: .current)
            currentConditions = WeatherConditions(
                tempF: weather.temperature.converted(to: .fahrenheit).value,
                humidity: weather.humidity * 100,
                condition: WeatherConditionType(from: weather.condition),
                uvIndex: Int(weather.uvIndex.value)
            )
            lastError = nil
        } catch {
            currentConditions = nil
            lastError = error.localizedDescription
        }
    }
}
