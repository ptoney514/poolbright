import Foundation

struct WeatherAlert {
    enum Severity {
        case info
        case warning
    }

    let icon: String
    let title: String
    let message: String
    let severity: Severity
}

struct WeatherAdvisor {

    static func evaluate(_ conditions: WeatherConditions) -> [WeatherAlert] {
        var alerts: [WeatherAlert] = []

        if conditions.uvIndex > 8 {
            alerts.append(WeatherAlert(
                icon: "sun.max.trianglebadge.exclamationmark",
                title: "High UV",
                message: "High UV today — chlorine burns off faster. Consider testing FC this evening.",
                severity: .warning
            ))
        }

        if conditions.tempF > 90 {
            alerts.append(WeatherAlert(
                icon: "thermometer.sun.fill",
                title: "Hot Day",
                message: "Hot day! Warm water increases algae risk. Keep FC levels up.",
                severity: .warning
            ))
        }

        if conditions.condition.isRainy {
            alerts.append(WeatherAlert(
                icon: "cloud.rain.fill",
                title: "Rain Expected",
                message: "Rain expected — may dilute chemicals and lower pH.",
                severity: .info
            ))
        }

        if conditions.humidity > 80 {
            alerts.append(WeatherAlert(
                icon: "humidity.fill",
                title: "High Humidity",
                message: "High humidity can slow evaporation but watch for algae.",
                severity: .info
            ))
        }

        return alerts
    }
}
