import Foundation

enum WeatherAvailabilityContext {
    case home
    case insights
}

enum WeatherAvailabilityCopy {
    static func unavailableMessage(
        context: WeatherAvailabilityContext,
        hasPool: Bool,
        hasCoordinates: Bool,
        lastError: String?
    ) -> String {
        if let lastError,
           !lastError.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return sanitized(lastError)
        }

        if !hasPool {
            switch context {
            case .home:
                return "Set up a water body and location to unlock live WeatherKit guidance."
            case .insights:
                return "Set up a water body and location to view live weather impact."
            }
        }

        if !hasCoordinates {
            switch context {
            case .home:
                return "Set a verified location to unlock live WeatherKit dosage guidance."
            case .insights:
                return "Add or verify location coordinates to activate live WeatherKit forecasts."
            }
        }

        return "Live weather is currently unavailable. Pull to refresh or try again shortly."
    }

    private static func sanitized(_ lastError: String) -> String {
        let lower = lastError.lowercased()

        if lower.contains("weatherdaemon") || lower.contains("wdsjwtauthenticator") || lower.contains("jwt") {
            return "Live weather authentication failed for this build. Update the app from TestFlight and try again."
        }

        return lastError
    }
}
