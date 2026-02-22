import Foundation
import SwiftData

@Model
final class PoolNote {
    var id: UUID
    var pool: Pool?
    var content: String
    var createdAt: Date

    init(
        id: UUID = UUID(),
        pool: Pool? = nil,
        content: String,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.pool = pool
        self.content = content
        self.createdAt = createdAt
    }
}
