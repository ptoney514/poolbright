import Foundation
import CoreLocation

struct GeocodedLocation {
    let latitude: Double
    let longitude: Double
    let zip: String?
    let city: String?
    let state: String?
}

@MainActor
final class GeocodingService {
    static let shared = GeocodingService()

    private let geocoder = CLGeocoder()
    private var cache: [String: GeocodedLocation] = [:]

    private init() {}

    func geocode(zip: String, city: String, state: String) async -> GeocodedLocation? {
        let trimmedZip = zip.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedCity = city.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedState = state.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedZip.isEmpty || !trimmedCity.isEmpty || !trimmedState.isEmpty else {
            return nil
        }

        var queries: [String] = []

        if !trimmedZip.isEmpty {
            queries.append("\(trimmedZip), USA")
        }

        let cityState = [trimmedCity, trimmedState]
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
        if !cityState.isEmpty {
            queries.append("\(cityState), USA")
        }

        let full = [trimmedCity, trimmedState, trimmedZip]
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
        if !full.isEmpty {
            queries.append("\(full), USA")
        }

        var seen = Set<String>()
        for query in queries where seen.insert(query).inserted {
            if let cached = cache[query] {
                return cached
            }

            if let result = await geocode(query: query) {
                cache[query] = result
                return result
            }
        }

        return nil
    }

    private func geocode(query: String) async -> GeocodedLocation? {
        do {
            let placemarks = try await geocoder.geocodeAddressString(
                query,
                in: nil,
                preferredLocale: Locale(identifier: "en_US")
            )

            guard
                let placemark = placemarks.first,
                let location = placemark.location
            else {
                return nil
            }

            return GeocodedLocation(
                latitude: location.coordinate.latitude,
                longitude: location.coordinate.longitude,
                zip: placemark.postalCode,
                city: placemark.locality,
                state: placemark.administrativeArea
            )
        } catch {
            return nil
        }
    }
}
