import Foundation
import WeatherKit
import CoreLocation

struct WeatherConditions {
    let tempF: Double
    let humidity: Double
    let condition: WeatherConditionType
    let uvIndex: Int
    let windSpeed: Double?
    let precipitationLast24Hours: Double?

    init(
        tempF: Double,
        humidity: Double,
        condition: WeatherConditionType,
        uvIndex: Int,
        windSpeed: Double? = nil,
        precipitationLast24Hours: Double? = nil
    ) {
        self.tempF = tempF
        self.humidity = humidity
        self.condition = condition
        self.uvIndex = uvIndex
        self.windSpeed = windSpeed
        self.precipitationLast24Hours = precipitationLast24Hours
    }

    /// Convert to a WeatherSnapshot for storage with readings
    func toWeatherSnapshot() -> WeatherSnapshot {
        WeatherSnapshot(
            uvIndex: uvIndex,
            tempF: tempF,
            humidity: humidity,
            windSpeed: windSpeed,
            rainLast7Days: nil,
            capturedAt: Date()
        )
    }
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

    var currentConditions: WeatherConditions?
    var lastError: String?
    private(set) var lastTechnicalError: String?
    var isLoading = false
    private(set) var lastLatitude: Double?
    private(set) var lastLongitude: Double?
    private var latestRequestID = UUID()

    private let service = WeatherKit.WeatherService.shared

    init() {}

    var diagnosticDetailsForDisplay: String? {
        guard let lastTechnicalError = sanitizedTechnicalError(lastTechnicalError) else {
            return nil
        }

        if shouldSurfaceTechnicalDetails(userFacingError: lastError, technicalError: lastTechnicalError) {
            return "Details: \(lastTechnicalError)"
        }

        return nil
    }

    func liveConditions(for latitude: Double, longitude: Double) -> WeatherConditions? {
        guard isCurrentData(for: latitude, longitude: longitude) else { return nil }
        return currentConditions
    }

    func clearCachedConditions() {
        currentConditions = nil
        lastError = nil
        lastTechnicalError = nil
        lastLatitude = nil
        lastLongitude = nil
        latestRequestID = UUID()
    }

    private func isCurrentData(for latitude: Double, longitude: Double) -> Bool {
        guard let lastLatitude, let lastLongitude, currentConditions != nil else {
            return false
        }

        let epsilon = 0.0001
        return abs(lastLatitude - latitude) < epsilon && abs(lastLongitude - longitude) < epsilon
    }

    func fetchWeather(latitude: Double, longitude: Double) async {
        let requestID = UUID()
        latestRequestID = requestID
        isLoading = true
        defer { isLoading = false }
        lastLatitude = latitude
        lastLongitude = longitude

        let location = CLLocation(latitude: latitude, longitude: longitude)
        do {
            let weather = try await service.weather(for: location, including: .current)
            guard latestRequestID == requestID else { return }
            currentConditions = WeatherConditions(
                tempF: weather.temperature.converted(to: .fahrenheit).value,
                humidity: weather.humidity * 100,
                condition: WeatherConditionType(from: weather.condition),
                uvIndex: Int(weather.uvIndex.value),
                windSpeed: weather.wind.speed.converted(to: .milesPerHour).value
            )
            lastError = nil
            lastTechnicalError = nil
        } catch {
            guard latestRequestID == requestID else { return }
            currentConditions = nil
            let technicalError = technicalDetails(from: error)
            let userFacingError = userFacingError(from: error)
            lastTechnicalError = technicalError
            lastError = userFacingError

            let nsError = error as NSError
            ObservabilityService.shared.capture(
                message: technicalError,
                level: .warning,
                context: [
                    "scope": "weatherkit_fetch",
                    "error_domain": nsError.domain,
                    "error_code": String(nsError.code),
                    "user_facing_error": userFacingError,
                    "bundle_identifier": Bundle.main.bundleIdentifier ?? "unknown",
                    "embedded_profile": embeddedProvisioningProfileStatus,
                    "receipt_status": appStoreReceiptStatus
                ],
                errorType: String(reflecting: type(of: error))
            )
        }
    }

    private func userFacingError(from error: Error) -> String {
        let nsError = error as NSError
        let raw = nsError.localizedDescription
        let lower = raw.lowercased()

        if lower.contains("weatherdaemon") || lower.contains("wdsjwtauthenticator") || lower.contains("jwt") {
            return "Live weather authentication failed for this build. Update the app from TestFlight and try again. If it persists, weather capability may be misconfigured."
        }

        if nsError.domain == NSURLErrorDomain {
            if nsError.code == NSURLErrorTimedOut {
                return "Weather service timed out. Please try again in a moment."
            }

            if nsError.code == NSURLErrorNotConnectedToInternet || nsError.code == NSURLErrorNetworkConnectionLost {
                return "You're offline. Connect to the internet to load live weather."
            }
        }

        if lower.contains("offline") || lower.contains("internet connection appears to be offline") {
            return "You're offline. Connect to the internet to load live weather."
        }

        return "Live weather is currently unavailable. Please try again shortly."
    }

    private func technicalDetails(from error: Error) -> String {
        let nsError = error as NSError
        let description = sanitizedTechnicalError(nsError.localizedDescription) ?? "Unknown WeatherKit error"
        let enrichedDescription: String

        if isWeatherAuthenticationFailure(description) {
            var diagnostics = [description]

            if let bundleIdentifier = Bundle.main.bundleIdentifier, !bundleIdentifier.isEmpty {
                diagnostics.append("Bundle: \(bundleIdentifier)")
            }

            let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "unknown"
            let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "unknown"
            diagnostics.append("Version: \(version) (\(build))")

            enrichedDescription = diagnostics.joined(separator: " | ")
        } else {
            enrichedDescription = description
        }

        if nsError.domain.isEmpty {
            return enrichedDescription
        }

        return "\(nsError.domain) (\(nsError.code)): \(enrichedDescription)"
    }

    private func sanitizedTechnicalError(_ value: String?) -> String? {
        guard let value else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return trimmed.replacingOccurrences(of: "\n", with: " ")
    }

    private func shouldSurfaceTechnicalDetails(userFacingError: String?, technicalError: String) -> Bool {
        let environment = (Bundle.main.object(forInfoDictionaryKey: "OBS_ENVIRONMENT") as? String ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()

        if environment == "debug" || environment == "staging" || environment == "internal" {
            return true
        }

        let lowerTechnical = technicalError.lowercased()
        if lowerTechnical.contains("weatherdaemon")
            || lowerTechnical.contains("wdsjwtauthenticator")
            || lowerTechnical.contains("jwt")
            || lowerTechnical.contains("auth")
            || lowerTechnical.contains("capability")
            || lowerTechnical.contains("entitlement")
            || lowerTechnical.contains("provision") {
            return true
        }

        let lowerUserFacing = userFacingError?.lowercased() ?? ""
        return lowerUserFacing.contains("authentication failed")
    }

    private func isWeatherAuthenticationFailure(_ value: String) -> Bool {
        let lower = value.lowercased()
        return lower.contains("weatherdaemon")
            || lower.contains("wdsjwtauthenticator")
            || lower.contains("jwt")
    }

    private var embeddedProvisioningProfileStatus: String {
        Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision") == nil ? "absent" : "present"
    }

    private var appStoreReceiptStatus: String {
        guard let receiptURL = Bundle.main.appStoreReceiptURL else {
            return "missing"
        }

        guard FileManager.default.fileExists(atPath: receiptURL.path) else {
            return "missing"
        }

        let lastPathComponent = receiptURL.lastPathComponent.lowercased()
        if lastPathComponent.contains("sandboxreceipt") {
            return "sandbox"
        }

        return "production"
    }
}
