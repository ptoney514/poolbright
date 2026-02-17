import SwiftUI
import SwiftData

@Observable
@MainActor
final class PoolProfileViewModel {
    var pool: Pool?
    var isEditing = false
    var showingDeleteConfirmation = false

    // Editable fields
    var editName: String = ""
    var editVolumeText: String = ""
    var editPoolType: String = "inground"
    var editSurfaceType: SurfaceType = .plaster
    var editSanitizerType: SanitizerType = .chlorine
    var editLocationZip: String = ""
    var editLocationCity: String = ""
    var editLocationState: String = ""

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

    func saveEdits() {
        guard let pool else { return }
        let name = editName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, editVolumeGallons >= 500 else { return }

        pool.name = name
        pool.volumeGallons = editVolumeGallons
        pool.poolType = editPoolType
        pool.surfaceType = editSurfaceType.rawValue
        pool.sanitizerType = editSanitizerType.rawValue
        pool.locationZip = editLocationZip.trimmingCharacters(in: .whitespacesAndNewlines)
        pool.locationCity = editLocationCity.trimmingCharacters(in: .whitespacesAndNewlines)
        pool.locationState = editLocationState.trimmingCharacters(in: .whitespacesAndNewlines)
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
        pool?.poolType == "inground" ? "In-Ground" : "Above-Ground"
    }

    var readingCount: Int {
        pool?.readings.count ?? 0
    }

    var createdDateFormatted: String {
        pool?.createdAt.formatted(date: .abbreviated, time: .omitted) ?? "--"
    }
}
