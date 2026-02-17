import Foundation
import SwiftData

@MainActor
@Observable
final class SyncManager {
    var isSyncing = false
    var lastSyncDate: Date?

    private let apiClient: APIClient
    private let networkMonitor: NetworkMonitor

    init(apiClient: APIClient? = nil, networkMonitor: NetworkMonitor? = nil) {
        self.apiClient = apiClient ?? APIClient.shared
        self.networkMonitor = networkMonitor ?? NetworkMonitor.shared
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
                try await processMutation(mutation)
                mutation.syncedAt = Date()
            } catch {
                mutation.retryCount += 1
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

        // Try to sync immediately if online
        Task {
            await syncPendingMutations(modelContext: modelContext)
        }
    }

    private func processMutation(_ mutation: MutationRecord) async throws {
        switch (mutation.entityType, mutation.operation) {
        case ("reading", "create"):
            // Decode payload and send to API
            guard let data = mutation.payloadJSON.data(using: .utf8) else { return }
            let request = try JSONDecoder().decode(CreateReadingRequest.self, from: data)
            _ = try await apiClient.createReading(poolId: mutation.entityId.uuidString, reading: request)

        case ("reading", "update"):
            guard let data = mutation.payloadJSON.data(using: .utf8) else { return }
            let request = try JSONDecoder().decode(UpdateReadingRequest.self, from: data)
            _ = try await apiClient.updateReading(readingId: mutation.entityId.uuidString, update: request)

        default:
            break
        }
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
