import Foundation
import SwiftData

@MainActor
final class CloudHydrationService {
    static let shared = CloudHydrationService()

    private let apiClient: any CloudSyncAPI

    init(apiClient: any CloudSyncAPI = APIClient.shared) {
        self.apiClient = apiClient
    }

    func hydrateIfNeeded(modelContext: ModelContext, userId: String) async {
        guard AuthManager.shared.isAuthenticated else { return }
        guard EntitlementManager.shared.hasAccess(to: .cloudSync) else { return }

        do {
            let remotePools = try await apiClient.fetchPools()
            for remotePool in remotePools {
                let localPool = upsertPool(remotePool, userId: userId, modelContext: modelContext)
                let paginated = try await apiClient.fetchReadings(poolId: remotePool.id, page: 1, limit: 100)
                for remoteReading in paginated.readings {
                    _ = upsertReading(remoteReading, localPool: localPool, modelContext: modelContext)
                }
            }
            try? modelContext.save()
        } catch {
            print("[PoolBright] Cloud hydration skipped: \(error.localizedDescription)")
        }
    }

    private func upsertPool(_ remotePool: APIPool, userId: String, modelContext: ModelContext) -> Pool {
        let remotePoolID = remotePool.id
        let descriptor = FetchDescriptor<Pool>(
            predicate: #Predicate { pool in
                pool.serverId == remotePoolID
            }
        )

        let pool = (try? modelContext.fetch(descriptor).first)
            ?? Pool(
                userId: userId,
                name: remotePool.name,
                volumeGallons: remotePool.volumeGallons,
                poolType: remotePool.poolType,
                surfaceType: SurfaceType(rawValue: remotePool.surfaceType) ?? .plaster,
                sanitizerType: SanitizerType(rawValue: remotePool.sanitizerType) ?? .chlorine,
                locationZip: remotePool.locationZip ?? "",
                locationCity: remotePool.locationCity ?? "",
                locationState: remotePool.locationState ?? "",
                locationLat: remotePool.locationLat,
                locationLon: remotePool.locationLon
            )

        if pool.modelContext == nil {
            modelContext.insert(pool)
        }

        pool.userId = userId
        pool.serverId = remotePool.id
        pool.name = remotePool.name
        pool.volumeGallons = remotePool.volumeGallons
        pool.poolType = remotePool.poolType
        pool.surfaceType = remotePool.surfaceType
        pool.sanitizerType = remotePool.sanitizerType
        pool.locationZip = remotePool.locationZip ?? ""
        pool.locationCity = remotePool.locationCity ?? ""
        pool.locationState = remotePool.locationState ?? ""
        pool.locationLat = remotePool.locationLat
        pool.locationLon = remotePool.locationLon
        pool.updatedAt = remotePool.updatedAt ?? Date()

        return pool
    }

    @discardableResult
    private func upsertReading(_ remoteReading: APIReading, localPool: Pool, modelContext: ModelContext) -> Reading {
        let remoteReadingID = remoteReading.id
        let descriptor = FetchDescriptor<Reading>(
            predicate: #Predicate { reading in
                reading.serverId == remoteReadingID
            }
        )

        let reading = (try? modelContext.fetch(descriptor).first)
            ?? Reading(
                pool: localPool,
                fc: remoteReading.fc,
                ph: remoteReading.ph,
                ta: remoteReading.ta,
                cya: remoteReading.cya,
                ch: remoteReading.ch,
                tempF: remoteReading.tempF,
                waterClarity: remoteReading.waterClarity.flatMap { WaterClarity(rawValue: $0) },
                createdAt: remoteReading.createdAt ?? Date()
            )

        if reading.modelContext == nil {
            modelContext.insert(reading)
        }

        reading.pool = localPool
        reading.serverId = remoteReading.id
        reading.fc = remoteReading.fc
        reading.ph = remoteReading.ph
        reading.ta = remoteReading.ta
        reading.cya = remoteReading.cya
        reading.ch = remoteReading.ch
        reading.tempF = remoteReading.tempF
        reading.waterClarity = remoteReading.waterClarity.flatMap { WaterClarity(rawValue: $0) }
        reading.userRating = remoteReading.userRating
        reading.userFeedback = remoteReading.userFeedback
        if let remoteCreatedAt = remoteReading.createdAt {
            reading.createdAt = remoteCreatedAt
        }

        return reading
    }
}
