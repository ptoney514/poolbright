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

    // MARK: - Location
    var locationZip: String = ""
    var locationCity: String = ""
    var locationState: String = ""

    // MARK: - Validation
    var nameError: String?
    var volumeError: String?
    var locationError: String?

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
        if volumeGallons < 500 {
            volumeError = "Enter at least 500 gallons"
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
        if zip.count != 5 || !zip.allSatisfy(\.isNumber) {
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
    func createPool(in context: ModelContext) -> Pool {
        let pool = Pool(
            name: poolName.trimmingCharacters(in: .whitespacesAndNewlines),
            volumeGallons: volumeGallons,
            poolType: poolType,
            surfaceType: surfaceType,
            sanitizerType: sanitizerType,
            locationZip: locationZip.trimmingCharacters(in: .whitespacesAndNewlines),
            locationCity: locationCity.trimmingCharacters(in: .whitespacesAndNewlines),
            locationState: locationState.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        context.insert(pool)
        return pool
    }
}
