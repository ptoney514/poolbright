import Foundation

struct WeatherConditions {
    let tempF: Double
    let humidity: Double
    let condition: String
    let uvIndex: Int
}

protocol WeatherServiceProtocol {
    func getConditions(lat: Double, lon: Double) async -> WeatherConditions?
}

struct MockWeatherService: WeatherServiceProtocol {
    func getConditions(lat: Double, lon: Double) async -> WeatherConditions? {
        WeatherConditions(
            tempF: 85,
            humidity: 0.55,
            condition: "Sunny",
            uvIndex: 8
        )
    }
}
