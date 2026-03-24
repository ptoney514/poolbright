import SwiftUI
import SwiftData

@Observable
@MainActor
final class OnboardingViewModel {
    // MARK: - Pool Name
    var poolName: String = ""

    // MARK: - Pool Type
    var poolType: String = "inground"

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

    // MARK: - Validation
    var nameError: String?
    var volumeError: String?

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

    func canAdvance(from step: Int) -> Bool {
        switch step {
        case 0: return true // welcome
        case 1: return validateName() // pool setup (name + type + sanitizer)
        case 2: return validateVolume()
        default: return true
        }
    }

    // MARK: - Save Pool
    func createPool(in context: ModelContext) async -> Pool {
        let pool = Pool(
            userId: AuthManager.shared.currentUserId,
            name: poolName.trimmingCharacters(in: .whitespacesAndNewlines),
            volumeGallons: volumeGallons,
            poolType: poolType,
            surfaceType: .plaster,
            sanitizerType: sanitizerType,
            locationZip: "",
            locationCity: "",
            locationState: ""
        )

        context.insert(pool)
        return pool
    }
}
