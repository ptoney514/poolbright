import Foundation
import SwiftData

@MainActor
final class GuestDataMigrationService {
    static let shared = GuestDataMigrationService()

    private let apiClient: any CloudSyncAPI

    init(apiClient: any CloudSyncAPI = APIClient.shared) {
        self.apiClient = apiClient
    }

    /// Reassigns guest-owned SwiftData rows to the signed-in user after authentication.
    /// Returns the number of pools migrated.
    @discardableResult
    func migrateGuestDataIfNeeded(
        from previousUserId: String,
        to authenticatedUserId: String,
        modelContext: ModelContext,
        cloudSyncEnabled: Bool? = nil
    ) async -> Int {
        guard previousUserId == "guest", previousUserId != authenticatedUserId else {
            return 0
        }

        let descriptor = FetchDescriptor<Pool>(
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        let pools = (try? modelContext.fetch(descriptor)) ?? []
        let guestPools = pools.filter { $0.userId == previousUserId }
        guard !guestPools.isEmpty else { return 0 }

        for pool in guestPools {
            pool.userId = authenticatedUserId
            pool.updatedAt = Date()
        }
        try? modelContext.save()

        let shouldCloudSync = cloudSyncEnabled
            ?? (AuthManager.shared.isAuthenticated && EntitlementManager.shared.hasAccess(to: .cloudSync))
        await syncMigratedPoolsIfNeeded(guestPools, modelContext: modelContext, cloudSyncEnabled: shouldCloudSync)
        return guestPools.count
    }

    private func syncMigratedPoolsIfNeeded(
        _ pools: [Pool],
        modelContext: ModelContext,
        cloudSyncEnabled: Bool
    ) async {
        guard cloudSyncEnabled else { return }

        for pool in pools where pool.serverId == nil {
            let request = CreatePoolRequest(
                name: pool.name,
                volumeGallons: pool.volumeGallons,
                poolType: pool.poolType,
                surfaceType: pool.surfaceType,
                sanitizerType: pool.sanitizerType,
                locationZip: pool.locationZip,
                locationCity: pool.locationCity,
                locationState: pool.locationState,
                locationLat: pool.locationLat,
                locationLon: pool.locationLon
            )

            do {
                let apiPool = try await apiClient.createPool(request)
                pool.serverId = apiPool.id
                pool.updatedAt = Date()
            } catch {
                print("[PoolBright] Guest migration pool sync failed: \(error.localizedDescription)")
            }
        }

        for pool in pools {
            guard let serverPoolId = pool.serverId else { continue }
            await migrateReadingsIfNeeded(localPool: pool, serverPoolId: serverPoolId)
        }

        try? modelContext.save()
    }

    private func migrateReadingsIfNeeded(localPool: Pool, serverPoolId: String) async {
        let sortedReadings = localPool.readings.sorted { $0.createdAt < $1.createdAt }
        for reading in sortedReadings where reading.serverId == nil {
            let request = CreateReadingRequest(
                fc: reading.fc,
                ph: reading.ph,
                ta: reading.ta,
                cya: reading.cya,
                ch: reading.ch,
                tempF: reading.tempF,
                waterClarity: reading.waterClarity?.rawValue,
                dosageOutput: nil,
                userRating: reading.userRating,
                userFeedback: reading.userFeedback
            )

            do {
                let apiReading = try await apiClient.createReading(poolId: serverPoolId, reading: request)
                reading.serverId = apiReading.id
            } catch {
                print("[PoolBright] Guest migration reading sync failed: \(error.localizedDescription)")
            }
        }
    }
}
