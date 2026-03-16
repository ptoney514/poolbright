import Foundation

/// Captured weather conditions at the time of a reading, stored as JSON in Reading
struct WeatherSnapshot: Codable, Hashable {
    let uvIndex: Int
    let tempF: Double
    let humidity: Double
    let windSpeed: Double?
    let rainLast7Days: Double?
    let capturedAt: Date

    init(
        uvIndex: Int,
        tempF: Double,
        humidity: Double,
        windSpeed: Double? = nil,
        rainLast7Days: Double? = nil,
        capturedAt: Date = Date()
    ) {
        self.uvIndex = uvIndex
        self.tempF = tempF
        self.humidity = humidity
        self.windSpeed = windSpeed
        self.rainLast7Days = rainLast7Days
        self.capturedAt = capturedAt
    }

    var uvDescription: String {
        switch uvIndex {
        case 0...2: "Low"
        case 3...5: "Moderate"
        case 6...7: "High"
        case 8...10: "Very High"
        default: "Extreme"
        }
    }

    var isHighUV: Bool { uvIndex >= 6 }
    var isHot: Bool { tempF >= 85 }
    var hasRecentRain: Bool { (rainLast7Days ?? 0) > 0.1 }
    var isWindy: Bool { (windSpeed ?? 0) >= 15 }
}
