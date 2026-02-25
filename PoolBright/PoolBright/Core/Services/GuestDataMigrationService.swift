import Foundation
import SwiftData

@MainActor
final class GuestDataMigrationService {
    static let shared = GuestDataMigrationService()

    private init() {}

    /// Reassigns guest-owned SwiftData rows to the signed-in user after authentication.
    /// Returns the number of pools migrated.
    @discardableResult
    func migrateGuestDataIfNeeded(
        from previousUserId: String,
        to authenticatedUserId: String,
        modelContext: ModelContext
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

        await syncMigratedPoolsIfNeeded(guestPools, modelContext: modelContext)
        return guestPools.count
    }

    private func syncMigratedPoolsIfNeeded(_ pools: [Pool], modelContext: ModelContext) async {
        guard AuthManager.shared.isAuthenticated else { return }
        guard EntitlementManager.shared.hasAccess(to: .cloudSync) else { return }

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
                let apiPool = try await APIClient.shared.createPool(request)
                pool.serverId = apiPool.id
                pool.updatedAt = Date()

                // Phase 1 hook: wire reading/note/log migration to this server pool ID.
                enqueueChildEntityMigrationHook(localPool: pool, serverPoolId: apiPool.id, modelContext: modelContext)
            } catch {
                print("[PoolBright] Guest migration pool sync failed: \(error.localizedDescription)")
            }
        }

        try? modelContext.save()
    }

    private func enqueueChildEntityMigrationHook(localPool: Pool, serverPoolId: String, modelContext: ModelContext) {
        _ = localPool
        _ = serverPoolId
        _ = modelContext
        // Intentionally left as a hook for Phase 2 server-backed child entity migration.
    }
}
