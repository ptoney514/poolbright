import Foundation
import SwiftData

/// Offline sync queue — queues mutations when offline, replays when connected.
/// Phase 2: Will sync with Hono API on Cloudflare Workers.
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
    }
}
