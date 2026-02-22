import SwiftUI
import SwiftData

@Observable
@MainActor
final class PoolProfileViewModel {
    var pool: Pool?
    var isEditing = false
    var showingDeleteConfirmation = false
    var saveMessage: String?

    // Editable fields
    var editName: String = ""
    var editVolumeText: String = ""
    var editPoolType: String = "inground"
    var editSurfaceType: SurfaceType = .plaster
    var editSanitizerType: SanitizerType = .chlorine
    var editLocationZip: String = ""
    var editLocationCity: String = ""
    var editLocationState: String = ""
    private let geocodingService = GeocodingService.shared

    var editVolumeGallons: Int {
        Int(editVolumeText.filter { $0.isNumber }) ?? 0
    }

    func startEditing() {
        guard let pool else { return }
        editName = pool.name
        editVolumeText = "\(pool.volumeGallons)"
        editPoolType = pool.poolType
        editSurfaceType = pool.surface
        editSanitizerType = pool.sanitizer
        editLocationZip = pool.locationZip
        editLocationCity = pool.locationCity
        editLocationState = pool.locationState
        isEditing = true
    }

    func cancelEditing() {
        isEditing = false
    }

    func saveEdits() async {
        guard let pool else { return }
        let name = editName.trimmingCharacters(in: .whitespacesAndNewlines)
        let minimumVolume = editPoolType == "spa" ? 100 : 500
        guard !name.isEmpty, editVolumeGallons >= minimumVolume, editVolumeGallons <= 100_000 else { return }

        pool.name = name
        pool.volumeGallons = editVolumeGallons
        pool.poolType = editPoolType
        pool.surfaceType = editSurfaceType.rawValue
        pool.sanitizerType = editSanitizerType.rawValue
        let trimmedZip = editLocationZip.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedCity = editLocationCity.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedState = editLocationState.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        pool.locationZip = trimmedZip
        pool.locationCity = trimmedCity
        pool.locationState = trimmedState

        let hasLocationInput = !trimmedZip.isEmpty || !trimmedCity.isEmpty || !trimmedState.isEmpty
        if hasLocationInput,
           let geocoded = await geocodingService.geocode(zip: trimmedZip, city: trimmedCity, state: trimmedState) {
            pool.locationLat = geocoded.latitude
            pool.locationLon = geocoded.longitude
            saveMessage = nil
        } else if hasLocationInput {
            pool.locationLat = nil
            pool.locationLon = nil
            saveMessage = "Saved, but location could not be verified for live WeatherKit yet."
        } else {
            pool.locationLat = nil
            pool.locationLon = nil
            saveMessage = nil
        }

        pool.updatedAt = Date()
        isEditing = false
    }

    func deletePool(from context: ModelContext, appState: AppState) {
        guard let pool else { return }
        context.delete(pool)
        appState.currentPool = nil
        appState.hasCompletedOnboarding = false
    }

    // Display helpers
    var poolTypeLabel: String {
        switch pool?.poolType {
        case "inground": "In-Ground"
        case "aboveground": "Above-Ground"
        case "spa": "Hot Tub / Spa"
        default: "Custom"
        }
    }

    var readingCount: Int {
        pool?.readings.count ?? 0
    }

    var createdDateFormatted: String {
        pool?.createdAt.formatted(date: .abbreviated, time: .omitted) ?? "--"
    }
}
