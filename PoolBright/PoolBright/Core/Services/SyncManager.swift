import Foundation
import SwiftData

@MainActor
@Observable
final class SyncManager {
    static let shared = SyncManager()

    var isSyncing = false
    var lastSyncDate: Date?

    private let apiClient: any CloudSyncAPI
    private let networkMonitor: NetworkMonitor
    private let autoSyncOnQueue: Bool

    init(
        apiClient: any CloudSyncAPI = APIClient.shared,
        networkMonitor: NetworkMonitor? = nil,
        autoSyncOnQueue: Bool = true
    ) {
        self.apiClient = apiClient
        self.networkMonitor = networkMonitor ?? NetworkMonitor.shared
        self.autoSyncOnQueue = autoSyncOnQueue
    }

    /// Process all pending mutations in the queue
    func syncPendingMutations(modelContext: ModelContext) async {
        guard networkMonitor.isConnected else { return }
        guard !isSyncing else { return }

        isSyncing = true
        defer { isSyncing = false }

        let descriptor = FetchDescriptor<MutationRecord>(
            predicate: #Predicate { $0.syncedAt == nil },
            sortBy: [SortDescriptor(\.createdAt, order: .forward)]
        )

        guard let pending = try? modelContext.fetch(descriptor), !pending.isEmpty else {
            return
        }

        for mutation in pending {
            do {
                try await processMutation(mutation, modelContext: modelContext)
                mutation.syncedAt = Date()
            } catch {
                mutation.retryCount += 1
                ObservabilityService.shared.track(
                    AnalyticsEvent.syncMutationFailed,
                    properties: [
                        "entity_type": mutation.entityType,
                        "operation": mutation.operation,
                        "retry_count": String(mutation.retryCount)
                    ]
                )
                ObservabilityService.shared.capture(
                    error: error,
                    level: .warning,
                    context: [
                        "scope": "sync_mutation",
                        "entity_type": mutation.entityType,
                        "operation": mutation.operation,
                        "retry_count": String(mutation.retryCount)
                    ]
                )
                if mutation.retryCount >= 5 {
                    // Give up after 5 retries — mark as failed by setting a very old sync date
                    mutation.syncedAt = Date.distantPast
                }
            }
        }

        try? modelContext.save()
        lastSyncDate = Date()
    }

    /// Queue a mutation for offline sync
    func queueMutation(
        entityType: String,
        entityId: UUID,
        operation: String,
        payload: Encodable,
        modelContext: ModelContext
    ) {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        guard let data = try? encoder.encode(AnyEncodable(payload)),
              let json = String(data: data, encoding: .utf8) else { return }

        let record = MutationRecord(
            entityType: entityType,
            entityId: entityId,
            operation: operation,
            payloadJSON: json
        )
        modelContext.insert(record)
        try? modelContext.save()

        if autoSyncOnQueue {
            // Try to sync immediately if online
            Task {
                await syncPendingMutations(modelContext: modelContext)
            }
        }
    }

    private func processMutation(_ mutation: MutationRecord, modelContext: ModelContext) async throws {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase

        switch (mutation.entityType, mutation.operation) {
        case ("pool", "create"):
            guard let data = mutation.payloadJSON.data(using: .utf8) else { return }
            let payload = try decoder.decode(CreatePoolSyncPayload.self, from: data)
            let apiPool = try await apiClient.createPool(payload.request)
            let localPoolId = payload.localPoolId
            let descriptor = FetchDescriptor<Pool>(
                predicate: #Predicate { $0.id == localPoolId }
            )
            if let localPool = try? modelContext.fetch(descriptor).first {
                localPool.serverId = apiPool.id
                localPool.updatedAt = Date()
            }

        case ("pool", "update"):
            guard let data = mutation.payloadJSON.data(using: .utf8) else { return }
            let payload = try decoder.decode(UpdatePoolSyncPayload.self, from: data)
            _ = try await apiClient.updatePool(poolId: payload.serverPoolId, pool: payload.request)

        case ("pool", "delete"):
            guard let data = mutation.payloadJSON.data(using: .utf8) else { return }
            let payload = try decoder.decode(DeletePoolSyncPayload.self, from: data)
            try await apiClient.deletePool(poolId: payload.serverPoolId)

        case ("reading", "create"):
            guard let data = mutation.payloadJSON.data(using: .utf8) else { return }
            let payload = try decoder.decode(CreateReadingSyncPayload.self, from: data)
            let apiReading = try await apiClient.createReading(poolId: payload.serverPoolId, reading: payload.request)
            let localReadingId = payload.localReadingId
            let descriptor = FetchDescriptor<Reading>(
                predicate: #Predicate { $0.id == localReadingId }
            )
            if let localReading = try? modelContext.fetch(descriptor).first {
                localReading.serverId = apiReading.id
            }

        case ("reading", "update"):
            guard let data = mutation.payloadJSON.data(using: .utf8) else { return }
            let payload = try decoder.decode(UpdateReadingSyncPayload.self, from: data)
            _ = try await apiClient.updateReading(readingId: payload.serverReadingId, update: payload.request)

        default:
            break
        }

        try? modelContext.save()
    }
}

// MARK: - Type-erased encodable wrapper

private struct AnyEncodable: Encodable {
    private let _encode: (Encoder) throws -> Void

    init(_ wrapped: Encodable) {
        _encode = { encoder in
            try wrapped.encode(to: encoder)
        }
    }

    func encode(to encoder: Encoder) throws {
        try _encode(encoder)
    }
}
