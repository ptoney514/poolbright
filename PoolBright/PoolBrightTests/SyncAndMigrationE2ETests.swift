import Foundation
import SwiftData
import Testing
@testable import PoolBright

@Suite("Sync and Migration E2E Tests")
struct SyncAndMigrationE2ETests {

    private func makeContainer() throws -> ModelContainer {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        return try ModelContainer(
            for: Pool.self, Reading.self, MutationRecord.self, ChemicalLog.self, PoolNote.self,
            configurations: config
        )
    }

    @MainActor
    private func drainSyncQueue(syncManager: SyncManager, modelContext: ModelContext) async {
        let pendingDescriptor = FetchDescriptor<MutationRecord>(
            predicate: #Predicate { $0.syncedAt == nil }
        )

        for _ in 0..<20 {
            await syncManager.syncPendingMutations(modelContext: modelContext)
            let pending = (try? modelContext.fetch(pendingDescriptor)) ?? []
            if pending.isEmpty {
                return
            }
            try? await Task.sleep(nanoseconds: 50_000_000)
        }
    }

    @Test("Sync manager processes pool and reading lifecycle mutations")
    @MainActor
    func syncManagerLifecycle() async throws {
        let container = try makeContainer()
        let context = container.mainContext

        let mockAPI = MockCloudSyncAPI()
        let monitor = NetworkMonitor(startMonitoring: false)
        monitor.isConnected = true
        let syncManager = SyncManager(apiClient: mockAPI, networkMonitor: monitor, autoSyncOnQueue: false)

        let localPool = Pool(userId: "user-1", name: "Backyard", volumeGallons: 15000)
        context.insert(localPool)
        try context.save()

        let createPoolPayload = CreatePoolSyncPayload(
            localPoolId: localPool.id,
            request: CreatePoolRequest(
                name: localPool.name,
                volumeGallons: localPool.volumeGallons,
                poolType: localPool.poolType,
                surfaceType: localPool.surfaceType,
                sanitizerType: localPool.sanitizerType,
                locationZip: nil,
                locationCity: nil,
                locationState: nil,
                locationLat: nil,
                locationLon: nil
            )
        )
        syncManager.queueMutation(
            entityType: "pool",
            entityId: localPool.id,
            operation: "create",
            payload: createPoolPayload,
            modelContext: context
        )
        await drainSyncQueue(syncManager: syncManager, modelContext: context)

        #expect(localPool.serverId == "pool-1")

        let reading = Reading(pool: localPool, fc: 2.0, ph: 7.8, ta: 75, cya: 30, waterClarity: .clear)
        context.insert(reading)
        try context.save()

        let createReadingPayload = CreateReadingSyncPayload(
            localReadingId: reading.id,
            serverPoolId: "pool-1",
            request: CreateReadingRequest(
                fc: reading.fc,
                ph: reading.ph,
                ta: reading.ta,
                cya: reading.cya,
                ch: reading.ch,
                tempF: reading.tempF,
                waterClarity: reading.waterClarity?.rawValue,
                dosageOutput: nil,
                userRating: nil,
                userFeedback: nil
            )
        )
        syncManager.queueMutation(
            entityType: "reading",
            entityId: reading.id,
            operation: "create",
            payload: createReadingPayload,
            modelContext: context
        )
        await drainSyncQueue(syncManager: syncManager, modelContext: context)

        #expect(reading.serverId == "reading-1")

        let updateReadingPayload = UpdateReadingSyncPayload(
            serverReadingId: "reading-1",
            request: UpdateReadingRequest(userRating: 4, userFeedback: "Clear guidance")
        )
        syncManager.queueMutation(
            entityType: "reading",
            entityId: reading.id,
            operation: "update",
            payload: updateReadingPayload,
            modelContext: context
        )
        await drainSyncQueue(syncManager: syncManager, modelContext: context)

        let deletePoolPayload = DeletePoolSyncPayload(serverPoolId: "pool-1")
        syncManager.queueMutation(
            entityType: "pool",
            entityId: localPool.id,
            operation: "delete",
            payload: deletePoolPayload,
            modelContext: context
        )
        await drainSyncQueue(syncManager: syncManager, modelContext: context)

        let updatedReadingIDs = await mockAPI.updatedReadingIDs()
        let deletedPoolIDs = await mockAPI.deletedPoolIDs()
        #expect(updatedReadingIDs.contains("reading-1"))
        #expect(deletedPoolIDs.contains("pool-1"))

        let mutations = try context.fetch(FetchDescriptor<MutationRecord>())
        #expect(mutations.allSatisfy { $0.syncedAt != nil })
    }

    @Test("Sync manager backs off retryable failures until retry window")
    @MainActor
    func syncManagerBackoffDefersRetry() async throws {
        let container = try makeContainer()
        let context = container.mainContext

        let api = SequencedCloudSyncAPI(createPoolOutcomes: [.retryableFailure, .success])
        let monitor = NetworkMonitor(startMonitoring: false)
        monitor.isConnected = true
        let syncManager = SyncManager(apiClient: api, networkMonitor: monitor, autoSyncOnQueue: false)

        let localPool = Pool(userId: "user-1", name: "Backyard", volumeGallons: 15000)
        context.insert(localPool)
        try context.save()

        let payload = CreatePoolSyncPayload(
            localPoolId: localPool.id,
            request: CreatePoolRequest(
                name: localPool.name,
                volumeGallons: localPool.volumeGallons,
                poolType: localPool.poolType,
                surfaceType: localPool.surfaceType,
                sanitizerType: localPool.sanitizerType,
                locationZip: nil,
                locationCity: nil,
                locationState: nil,
                locationLat: nil,
                locationLon: nil
            )
        )
        syncManager.queueMutation(
            entityType: "pool",
            entityId: localPool.id,
            operation: "create",
            payload: payload,
            modelContext: context
        )

        await syncManager.syncPendingMutations(modelContext: context)
        let firstCallCount = await api.createPoolCallCount()
        #expect(firstCallCount == 1)

        let mutationDescriptor = FetchDescriptor<MutationRecord>()
        let firstMutation = try context.fetch(mutationDescriptor).first
        #expect(firstMutation?.syncedAt == nil)
        #expect(firstMutation?.retryCount == 1)
        #expect(firstMutation?.nextRetryAt != nil)

        await syncManager.syncPendingMutations(modelContext: context)
        let secondCallCount = await api.createPoolCallCount()
        #expect(secondCallCount == 1)

        firstMutation?.nextRetryAt = Date().addingTimeInterval(-1)
        try context.save()

        await syncManager.syncPendingMutations(modelContext: context)
        let thirdCallCount = await api.createPoolCallCount()
        #expect(thirdCallCount == 2)
        #expect(localPool.serverId == "pool-1")
    }

    @Test("Dead-lettered mutations can be retried from in-app recovery")
    @MainActor
    func syncManagerDeadLetterRecovery() async throws {
        let container = try makeContainer()
        let context = container.mainContext

        let api = SequencedCloudSyncAPI(createPoolOutcomes: [.nonRetryableFailure, .success])
        let monitor = NetworkMonitor(startMonitoring: false)
        monitor.isConnected = true
        let syncManager = SyncManager(apiClient: api, networkMonitor: monitor, autoSyncOnQueue: false)

        let localPool = Pool(userId: "user-1", name: "Backyard", volumeGallons: 15000)
        context.insert(localPool)
        try context.save()

        let payload = CreatePoolSyncPayload(
            localPoolId: localPool.id,
            request: CreatePoolRequest(
                name: localPool.name,
                volumeGallons: localPool.volumeGallons,
                poolType: localPool.poolType,
                surfaceType: localPool.surfaceType,
                sanitizerType: localPool.sanitizerType,
                locationZip: nil,
                locationCity: nil,
                locationState: nil,
                locationLat: nil,
                locationLon: nil
            )
        )
        syncManager.queueMutation(
            entityType: "pool",
            entityId: localPool.id,
            operation: "create",
            payload: payload,
            modelContext: context
        )

        await syncManager.syncPendingMutations(modelContext: context)

        let mutationDescriptor = FetchDescriptor<MutationRecord>()
        let mutation = try context.fetch(mutationDescriptor).first
        #expect(mutation?.deadLetteredAt != nil)
        #expect(mutation?.syncedAt == nil)
        #expect(syncManager.deadLetterMutationCount == 1)

        await syncManager.retryDeadLetterMutations(modelContext: context)
        #expect(localPool.serverId == "pool-1")

        let refreshedMutation = try context.fetch(mutationDescriptor).first
        #expect(refreshedMutation?.deadLetteredAt == nil)
        #expect(refreshedMutation?.syncedAt != nil)
        #expect(syncManager.deadLetterMutationCount == 0)
    }

    @Test("Guest migration syncs migrated pools and child readings to backend")
    @MainActor
    func guestMigrationSyncsChildReadings() async throws {
        let container = try makeContainer()
        let context = container.mainContext

        let guestPool = Pool(userId: "guest", name: "Guest Pool", volumeGallons: 12000)
        context.insert(guestPool)

        let guestReading = Reading(pool: guestPool, fc: 1.2, ph: 8.0, ta: 70, cya: 25, waterClarity: .hazy)
        context.insert(guestReading)
        try context.save()

        let mockAPI = MockCloudSyncAPI()
        let migrationService = GuestDataMigrationService(apiClient: mockAPI)

        let migratedCount = await migrationService.migrateGuestDataIfNeeded(
            from: "guest",
            to: "user-auth",
            modelContext: context,
            cloudSyncEnabled: true
        )

        #expect(migratedCount == 1)
        #expect(guestPool.userId == "user-auth")
        #expect(guestPool.serverId == "pool-1")
        #expect(guestReading.serverId == "reading-1")

        let createdPoolIDs = await mockAPI.createdPoolIDs()
        let createdReadingIDs = await mockAPI.createdReadingIDs()
        #expect(createdPoolIDs.contains("pool-1"))
        #expect(createdReadingIDs.contains("reading-1"))
    }
}

actor MockCloudSyncAPI: CloudSyncAPI {
    private var createdPools: [String] = []
    private var deletedPools: [String] = []
    private var createdReadings: [String] = []
    private var updatedReadings: [String] = []

    func createPool(_ pool: CreatePoolRequest) async throws -> APIPool {
        let id = "pool-\(createdPools.count + 1)"
        createdPools.append(id)
        return APIPool(
            id: id,
            userId: "user-auth",
            name: pool.name,
            volumeGallons: pool.volumeGallons,
            poolType: pool.poolType,
            surfaceType: pool.surfaceType,
            sanitizerType: pool.sanitizerType,
            locationZip: pool.locationZip,
            locationCity: pool.locationCity,
            locationState: pool.locationState,
            locationLat: pool.locationLat,
            locationLon: pool.locationLon,
            createdAt: Date(),
            updatedAt: Date()
        )
    }

    func updatePool(poolId: String, pool: UpdatePoolRequest) async throws -> APIPool {
        APIPool(
            id: poolId,
            userId: "user-auth",
            name: pool.name,
            volumeGallons: pool.volumeGallons,
            poolType: pool.poolType,
            surfaceType: pool.surfaceType,
            sanitizerType: pool.sanitizerType,
            locationZip: pool.locationZip,
            locationCity: pool.locationCity,
            locationState: pool.locationState,
            locationLat: pool.locationLat,
            locationLon: pool.locationLon,
            createdAt: Date(),
            updatedAt: Date()
        )
    }

    func deletePool(poolId: String) async throws {
        deletedPools.append(poolId)
    }

    func fetchPools() async throws -> [APIPool] {
        []
    }

    func createReading(poolId: String, reading: CreateReadingRequest) async throws -> APIReading {
        let id = "reading-\(createdReadings.count + 1)"
        createdReadings.append(id)
        return APIReading(
            id: id,
            poolId: poolId,
            fc: reading.fc,
            ph: reading.ph,
            ta: reading.ta,
            cya: reading.cya,
            ch: reading.ch,
            tempF: reading.tempF,
            waterClarity: reading.waterClarity,
            dosageOutput: nil,
            userRating: reading.userRating,
            userFeedback: reading.userFeedback,
            createdAt: Date(),
            updatedAt: Date()
        )
    }

    func updateReading(readingId: String, update: UpdateReadingRequest) async throws -> APIReading {
        updatedReadings.append(readingId)
        return APIReading(
            id: readingId,
            poolId: "pool-1",
            fc: nil,
            ph: nil,
            ta: nil,
            cya: nil,
            ch: nil,
            tempF: nil,
            waterClarity: nil,
            dosageOutput: nil,
            userRating: update.userRating,
            userFeedback: update.userFeedback,
            createdAt: Date(),
            updatedAt: Date()
        )
    }

    func fetchReadings(poolId: String, page: Int, limit: Int) async throws -> PaginatedReadings {
        PaginatedReadings(
            readings: [],
            pagination: .init(page: page, limit: limit, total: 0, totalPages: 0)
        )
    }

    func createdPoolIDs() -> [String] {
        createdPools
    }

    func deletedPoolIDs() -> [String] {
        deletedPools
    }

    func createdReadingIDs() -> [String] {
        createdReadings
    }

    func updatedReadingIDs() -> [String] {
        updatedReadings
    }
}

actor SequencedCloudSyncAPI: CloudSyncAPI {
    enum CreatePoolOutcome {
        case success
        case retryableFailure
        case nonRetryableFailure
    }

    private var createPoolOutcomes: [CreatePoolOutcome]
    private var createPoolCalls = 0

    init(createPoolOutcomes: [CreatePoolOutcome]) {
        self.createPoolOutcomes = createPoolOutcomes
    }

    func createPool(_ pool: CreatePoolRequest) async throws -> APIPool {
        createPoolCalls += 1
        let outcome = createPoolOutcomes.isEmpty ? .success : createPoolOutcomes.removeFirst()

        switch outcome {
        case .success:
            return APIPool(
                id: "pool-1",
                userId: "user-auth",
                name: pool.name,
                volumeGallons: pool.volumeGallons,
                poolType: pool.poolType,
                surfaceType: pool.surfaceType,
                sanitizerType: pool.sanitizerType,
                locationZip: pool.locationZip,
                locationCity: pool.locationCity,
                locationState: pool.locationState,
                locationLat: pool.locationLat,
                locationLon: pool.locationLon,
                createdAt: Date(),
                updatedAt: Date()
            )
        case .retryableFailure:
            throw APIClient.APIError.serverError(503, "Service unavailable")
        case .nonRetryableFailure:
            throw APIClient.APIError.decodingError("Payload schema mismatch")
        }
    }

    func updatePool(poolId: String, pool: UpdatePoolRequest) async throws -> APIPool {
        APIPool(
            id: poolId,
            userId: "user-auth",
            name: pool.name,
            volumeGallons: pool.volumeGallons,
            poolType: pool.poolType,
            surfaceType: pool.surfaceType,
            sanitizerType: pool.sanitizerType,
            locationZip: pool.locationZip,
            locationCity: pool.locationCity,
            locationState: pool.locationState,
            locationLat: pool.locationLat,
            locationLon: pool.locationLon,
            createdAt: Date(),
            updatedAt: Date()
        )
    }

    func deletePool(poolId: String) async throws {}

    func fetchPools() async throws -> [APIPool] {
        []
    }

    func createReading(poolId: String, reading: CreateReadingRequest) async throws -> APIReading {
        APIReading(
            id: "reading-1",
            poolId: poolId,
            fc: reading.fc,
            ph: reading.ph,
            ta: reading.ta,
            cya: reading.cya,
            ch: reading.ch,
            tempF: reading.tempF,
            waterClarity: reading.waterClarity,
            dosageOutput: nil,
            userRating: reading.userRating,
            userFeedback: reading.userFeedback,
            createdAt: Date(),
            updatedAt: Date()
        )
    }

    func updateReading(readingId: String, update: UpdateReadingRequest) async throws -> APIReading {
        APIReading(
            id: readingId,
            poolId: "pool-1",
            fc: nil,
            ph: nil,
            ta: nil,
            cya: nil,
            ch: nil,
            tempF: nil,
            waterClarity: nil,
            dosageOutput: nil,
            userRating: update.userRating,
            userFeedback: update.userFeedback,
            createdAt: Date(),
            updatedAt: Date()
        )
    }

    func fetchReadings(poolId: String, page: Int, limit: Int) async throws -> PaginatedReadings {
        PaginatedReadings(
            readings: [],
            pagination: .init(page: page, limit: limit, total: 0, totalPages: 0)
        )
    }

    func createPoolCallCount() -> Int {
        createPoolCalls
    }
}
