import SwiftUI
import SwiftData

@Observable
@MainActor
final class OnboardingViewModel {
    // MARK: - Pool Name
    var poolName: String = ""

    // MARK: - Pool Type
    var poolType: String = "inground"

    // MARK: - Surface Type
    var surfaceType: SurfaceType = .plaster

    // MARK: - Sanitizer Type
    var sanitizerType: SanitizerType = .chlorine

    // MARK: - Volume
    var volumeText: String = ""
    var volumeGallons: Int {
        Int(volumeText.filter { $0.isNumber }) ?? 0
    }
    var minimumVolumeGallons: Int {
        poolType == "spa" ? 100 : 500
    }

    // MARK: - Location
    var locationZip: String = ""
    var locationCity: String = ""
    var locationState: String = ""

    // MARK: - Validation
    var nameError: String?
    var volumeError: String?
    var locationError: String?
    var locationInfoMessage: String?
    private let geocodingService = GeocodingService.shared

    func validateName() -> Bool {
        let trimmed = poolName.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            nameError = "Give your pool a name"
            return false
        }
        nameError = nil
        return true
    }

    func validateVolume() -> Bool {
        if volumeGallons < minimumVolumeGallons {
            volumeError = "Enter at least \(minimumVolumeGallons) gallons"
            return false
        }
        if volumeGallons > 100_000 {
            volumeError = "Maximum 100,000 gallons"
            return false
        }
        volumeError = nil
        return true
    }

    func validateLocation() -> Bool {
        let zip = locationZip.trimmingCharacters(in: .whitespacesAndNewlines)
        let city = locationCity.trimmingCharacters(in: .whitespacesAndNewlines)
        let state = locationState.trimmingCharacters(in: .whitespacesAndNewlines)

        if zip.isEmpty && city.isEmpty && state.isEmpty {
            locationError = nil
            return true
        }

        if !zip.isEmpty && (zip.count != 5 || !zip.allSatisfy(\.isNumber)) {
            locationError = "Enter a valid 5-digit zip code"
            return false
        }

        locationError = nil
        return true
    }

    func canAdvance(from step: Int) -> Bool {
        switch step {
        case 0: return true // welcome
        case 1: return validateName()
        case 2: return true // poolType always has a default
        case 3: return true // surfaceType always has a default
        case 4: return true // sanitizerType always has a default
        case 5: return validateVolume()
        case 6: return validateLocation()
        default: return true
        }
    }

    // MARK: - Save Pool
    func createPool(in context: ModelContext) async -> Pool {
        let trimmedZip = locationZip.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedCity = locationCity.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedState = locationState.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()

        let pool = Pool(
            userId: AuthManager.shared.currentUserId,
            name: poolName.trimmingCharacters(in: .whitespacesAndNewlines),
            volumeGallons: volumeGallons,
            poolType: poolType,
            surfaceType: surfaceType,
            sanitizerType: sanitizerType,
            locationZip: trimmedZip,
            locationCity: trimmedCity,
            locationState: trimmedState
        )

        let hasLocationInput = !trimmedZip.isEmpty || !trimmedCity.isEmpty || !trimmedState.isEmpty

        if hasLocationInput,
           let geocoded = await geocodingService.geocode(zip: trimmedZip, city: trimmedCity, state: trimmedState) {
            pool.locationLat = geocoded.latitude
            pool.locationLon = geocoded.longitude
            locationInfoMessage = "Location verified for live WeatherKit."
        } else if hasLocationInput {
            locationInfoMessage = "Could not verify location yet. You can edit it later in My Pools."
        } else {
            locationInfoMessage = "No location added yet. Weather guidance can be enabled any time."
        }

        context.insert(pool)
        return pool
    }
}
