import Foundation
import SwiftData

@MainActor
final class PoolRepository {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func fetchAll(userId: String? = nil) -> [Pool] {
        let descriptor = FetchDescriptor<Pool>(
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        let allPools = (try? modelContext.fetch(descriptor)) ?? []
        if let userId {
            return allPools.filter { $0.userId == userId }
        }
        return allPools
    }

    func fetchById(_ id: UUID) -> Pool? {
        let descriptor = FetchDescriptor<Pool>(
            predicate: #Predicate { $0.id == id }
        )
        return try? modelContext.fetch(descriptor).first
    }

    func save(_ pool: Pool) {
        modelContext.insert(pool)
        try? modelContext.save()
    }

    func delete(_ pool: Pool) {
        modelContext.delete(pool)
        try? modelContext.save()
    }
}
