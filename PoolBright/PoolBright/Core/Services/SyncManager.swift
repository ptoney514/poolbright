import Foundation
import SwiftData

@MainActor
@Observable
final class SyncManager {
    static let shared = SyncManager()

    var isSyncing = false
    var lastSyncDate: Date?
    var pendingMutationCount = 0
    var deadLetterMutationCount = 0
    var nextRetryDate: Date?
    var lastSyncErrorMessage: String?

    private let apiClient: any CloudSyncAPI
    private let networkMonitor: NetworkMonitor
    private let autoSyncOnQueue: Bool
    private let maxRetryCount = 5
    private let baseRetryDelay: TimeInterval = 2
    private let maxRetryDelay: TimeInterval = 5 * 60

    init(
        apiClient: any CloudSyncAPI = APIClient.shared,
        networkMonitor: NetworkMonitor? = nil,
        autoSyncOnQueue: Bool = true
    ) {
        self.apiClient = apiClient
        self.networkMonitor = networkMonitor ?? NetworkMonitor.shared
        self.autoSyncOnQueue = autoSyncOnQueue
    }

    func refreshSyncStatus(modelContext: ModelContext) {
        let descriptor = FetchDescriptor<MutationRecord>(
            sortBy: [SortDescriptor(\.createdAt, order: .forward)]
        )
        guard let mutations = try? modelContext.fetch(descriptor) else {
            pendingMutationCount = 0
            deadLetterMutationCount = 0
            nextRetryDate = nil
            return
        }

        migrateLegacyDeadLetterMutationsIfNeeded(mutations, modelContext: modelContext)

        let now = Date()
        let deadLetters = mutations.filter(\.isDeadLetter)
        let pending = mutations.filter { $0.syncedAt == nil && !$0.isDeadLetter }
        let pendingRetryDates = pending.compactMap(\.nextRetryAt).filter { $0 > now }

        pendingMutationCount = pending.count
        deadLetterMutationCount = deadLetters.count
        nextRetryDate = pendingRetryDates.min()

        let latestError = (
            mutations
                .filter { $0.syncedAt == nil || $0.isDeadLetter }
                .max(by: { ($0.lastAttemptAt ?? $0.createdAt) < ($1.lastAttemptAt ?? $1.createdAt) })
        )?.lastErrorMessage

        if let latestError, !latestError.isEmpty {
            lastSyncErrorMessage = latestError
        } else if pendingMutationCount == 0, deadLetterMutationCount == 0 {
            lastSyncErrorMessage = nil
        }
    }

    /// Process all pending mutations in the queue
    func syncPendingMutations(modelContext: ModelContext) async {
        refreshSyncStatus(modelContext: modelContext)
        guard networkMonitor.isConnected else { return }
        guard !isSyncing else { return }

        isSyncing = true
        defer {
            isSyncing = false
            refreshSyncStatus(modelContext: modelContext)
        }

        let descriptor = FetchDescriptor<MutationRecord>(
            predicate: #Predicate { $0.syncedAt == nil && $0.deadLetteredAt == nil },
            sortBy: [SortDescriptor(\.createdAt, order: .forward)]
        )

        guard let pending = try? modelContext.fetch(descriptor), !pending.isEmpty else {
            return
        }

        let now = Date()
        for mutation in pending {
            if let nextRetryAt = mutation.nextRetryAt, nextRetryAt > now {
                continue
            }

            mutation.lastAttemptAt = Date()
            do {
                try await processMutation(mutation, modelContext: modelContext)
                mutation.syncedAt = Date()
                mutation.lastErrorMessage = nil
                mutation.nextRetryAt = nil
                mutation.deadLetteredAt = nil
            } catch {
                handleSyncFailure(for: mutation, error: error)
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
        refreshSyncStatus(modelContext: modelContext)

        if autoSyncOnQueue {
            // Try to sync immediately if online
            Task {
                await syncPendingMutations(modelContext: modelContext)
            }
        }
    }

    func retryDeadLetterMutations(modelContext: ModelContext) async {
        let descriptor = FetchDescriptor<MutationRecord>(
            sortBy: [SortDescriptor(\.createdAt, order: .forward)]
        )
        guard let mutations = try? modelContext.fetch(descriptor) else { return }

        var recoveredCount = 0
        for mutation in mutations where mutation.isDeadLetter {
            mutation.syncedAt = nil
            mutation.deadLetteredAt = nil
            mutation.retryCount = 0
            mutation.lastErrorMessage = nil
            mutation.nextRetryAt = nil
            mutation.lastAttemptAt = nil
            recoveredCount += 1
        }

        if recoveredCount > 0 {
            try? modelContext.save()
            ObservabilityService.shared.track(
                "sync_dead_letter_retry_requested",
                properties: ["mutation_count": String(recoveredCount)]
            )
        }

        refreshSyncStatus(modelContext: modelContext)
        await syncPendingMutations(modelContext: modelContext)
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

    private func handleSyncFailure(for mutation: MutationRecord, error: Error) {
        mutation.retryCount += 1
        mutation.lastErrorMessage = errorMessage(from: error)

        let retryable = isRetryable(error)

        ObservabilityService.shared.track(
            AnalyticsEvent.syncMutationFailed,
            properties: [
                "entity_type": mutation.entityType,
                "operation": mutation.operation,
                "retry_count": String(mutation.retryCount),
                "retryable": retryable ? "true" : "false"
            ]
        )
        ObservabilityService.shared.capture(
            error: error,
            level: .warning,
            context: [
                "scope": "sync_mutation",
                "entity_type": mutation.entityType,
                "operation": mutation.operation,
                "retry_count": String(mutation.retryCount),
                "retryable": retryable ? "true" : "false"
            ]
        )

        if !retryable || mutation.retryCount >= maxRetryCount {
            markDeadLetter(mutation, error: error, retryable: retryable)
            return
        }

        mutation.nextRetryAt = Date().addingTimeInterval(backoffDelay(forRetryCount: mutation.retryCount))
    }

    private func markDeadLetter(_ mutation: MutationRecord, error: Error, retryable: Bool) {
        mutation.syncedAt = nil
        mutation.nextRetryAt = nil
        mutation.deadLetteredAt = Date()

        ObservabilityService.shared.track(
            AnalyticsEvent.syncMutationDeadLettered,
            properties: [
                "entity_type": mutation.entityType,
                "operation": mutation.operation,
                "retry_count": String(mutation.retryCount),
                "retryable": retryable ? "true" : "false"
            ]
        )
        ObservabilityService.shared.capture(
            error: error,
            level: .warning,
            context: [
                "scope": "sync_dead_letter",
                "entity_type": mutation.entityType,
                "operation": mutation.operation,
                "retry_count": String(mutation.retryCount),
                "retryable": retryable ? "true" : "false"
            ]
        )
    }

    private func backoffDelay(forRetryCount retryCount: Int) -> TimeInterval {
        let exponent = max(0, retryCount - 1)
        let delay = baseRetryDelay * pow(2, Double(exponent))
        return min(maxRetryDelay, delay)
    }

    private func isRetryable(_ error: Error) -> Bool {
        if let apiError = error as? APIClient.APIError {
            switch apiError {
            case .networkError:
                return true
            case .serverError(let code, _):
                return code == 408 || code == 429 || (500...599).contains(code)
            case .invalidURL, .decodingError, .unauthorized:
                return false
            }
        }

        if error is DecodingError {
            return false
        }

        if let urlError = error as? URLError {
            switch urlError.code {
            case .notConnectedToInternet, .timedOut, .networkConnectionLost, .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed:
                return true
            default:
                return false
            }
        }

        return true
    }

    private func errorMessage(from error: Error) -> String {
        if let apiError = error as? APIClient.APIError {
            switch apiError {
            case .serverError(_, let message):
                return message
            default:
                return apiError.errorDescription ?? String(describing: apiError)
            }
        }
        return error.localizedDescription
    }

    private func migrateLegacyDeadLetterMutationsIfNeeded(
        _ mutations: [MutationRecord],
        modelContext: ModelContext
    ) {
        var didChange = false
        for mutation in mutations where mutation.deadLetteredAt == nil && mutation.syncedAt == Date.distantPast {
            mutation.syncedAt = nil
            mutation.deadLetteredAt = mutation.lastAttemptAt ?? mutation.createdAt
            didChange = true
        }

        if didChange {
            try? modelContext.save()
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
