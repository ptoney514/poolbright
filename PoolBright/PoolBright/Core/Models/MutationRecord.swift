import Foundation
import SwiftData

/// Offline sync queue — queues mutations when offline, then replays when connected.
@Model
final class MutationRecord {
    var id: UUID
    var entityType: String // "reading", "pool"
    var entityId: UUID
    var operation: String // "create", "update", "delete"
    var payloadJSON: String
    var createdAt: Date
    var syncedAt: Date?
    var retryCount: Int
    var lastAttemptAt: Date?
    var nextRetryAt: Date?
    var lastErrorMessage: String?
    var deadLetteredAt: Date?

    init(
        entityType: String,
        entityId: UUID,
        operation: String,
        payloadJSON: String
    ) {
        self.id = UUID()
        self.entityType = entityType
        self.entityId = entityId
        self.operation = operation
        self.payloadJSON = payloadJSON
        self.createdAt = Date()
        self.syncedAt = nil
        self.retryCount = 0
        self.lastAttemptAt = nil
        self.nextRetryAt = nil
        self.lastErrorMessage = nil
        self.deadLetteredAt = nil
    }

    var isDeadLetter: Bool {
        deadLetteredAt != nil || syncedAt == Date.distantPast
    }
}
