import Foundation
import SwiftData

/// Owns the fetch-geocode-evaluate weather lifecycle, eliminating duplicate
/// refreshWeather implementations across HomeView and InsightsView.
@MainActor
@Observable
final class WeatherStateManager {
    var weatherSnapshot: WeatherSnapshot?
    var weatherAlerts: [WeatherAlert] = []
    var isLoading: Bool = false

    private let weatherService: WeatherService

    init(weatherService: WeatherService? = nil) {
        self.weatherService = weatherService ?? WeatherService()
    }

    // MARK: - Public API

    /// Full weather lifecycle: geocode if needed, fetch, evaluate alerts.
    func refresh(for pool: Pool?, currentPoolID: UUID?, in modelContext: ModelContext) {
        guard let pool else {
            clear()
            return
        }

        let zip = pool.locationZip.trimmingCharacters(in: .whitespacesAndNewlines)
        let city = pool.locationCity.trimmingCharacters(in: .whitespacesAndNewlines)
        let state = pool.locationState.trimmingCharacters(in: .whitespacesAndNewlines)

        guard let latitude = pool.locationLat, let longitude = pool.locationLon else {
            weatherService.clearCachedConditions()
            weatherSnapshot = nil

            let hasLocationInput = !zip.isEmpty || !city.isEmpty || !state.isEmpty
            guard hasLocationInput else {
                weatherAlerts = []
                return
            }

            let poolID = pool.id
            isLoading = true
            Task { @MainActor in
                defer { isLoading = false }
                guard currentPoolID == poolID else { return }

                if let geocoded = await GeocodingService.shared.geocode(zip: zip, city: city, state: state) {
                    pool.locationLat = geocoded.latitude
                    pool.locationLon = geocoded.longitude
                    pool.updatedAt = Date()
                    try? modelContext.save()

                    await weatherService.fetchWeather(latitude: geocoded.latitude, longitude: geocoded.longitude)
                    guard currentPoolID == poolID else { return }

                    applyConditions(latitude: geocoded.latitude, longitude: geocoded.longitude)
                } else {
                    weatherAlerts = []
                }
            }
            return
        }

        let poolID = pool.id
        isLoading = true
        Task { @MainActor in
            defer { isLoading = false }
            await weatherService.fetchWeather(latitude: latitude, longitude: longitude)
            guard currentPoolID == poolID else { return }

            applyConditions(latitude: latitude, longitude: longitude)
        }
    }

    /// Live conditions from the underlying service, for direct display access.
    func liveConditions(for pool: Pool?) -> WeatherConditions? {
        guard let pool,
              let latitude = pool.locationLat,
              let longitude = pool.locationLon else { return nil }
        return weatherService.liveConditions(for: latitude, longitude: longitude)
    }

    /// The last error string from the weather service.
    var lastError: String? { weatherService.lastError }

    /// Diagnostic details for display from the weather service.
    var diagnosticDetailsForDisplay: String? { weatherService.diagnosticDetailsForDisplay }

    // MARK: - Private

    private func clear() {
        weatherService.clearCachedConditions()
        weatherSnapshot = nil
        weatherAlerts = []
    }

    private func applyConditions(latitude: Double, longitude: Double) {
        if let current = weatherService.liveConditions(for: latitude, longitude: longitude) {
            weatherSnapshot = current.toWeatherSnapshot()
            weatherAlerts = WeatherAdvisor.evaluate(current)
        } else {
            weatherSnapshot = nil
            weatherAlerts = []
        }
    }
}
