import Foundation
import SwiftData

@MainActor
final class ReadingRepository {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func fetchForPool(_ pool: Pool, limit: Int? = nil) -> [Reading] {
        let poolId = pool.id
        var descriptor = FetchDescriptor<Reading>(
            predicate: #Predicate { $0.pool?.id == poolId },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        if let limit {
            descriptor.fetchLimit = limit
        }
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    func fetchById(_ id: UUID) -> Reading? {
        let descriptor = FetchDescriptor<Reading>(
            predicate: #Predicate { $0.id == id }
        )
        return try? modelContext.fetch(descriptor).first
    }

    func save(_ reading: Reading) {
        modelContext.insert(reading)
        try? modelContext.save()
    }

    func delete(_ reading: Reading) {
        modelContext.delete(reading)
        try? modelContext.save()
    }

    func recentReadings(pool: Pool, count: Int) -> [Reading] {
        fetchForPool(pool, limit: count)
    }

    func fetchInDateRange(pool: Pool, from: Date, to: Date) -> [Reading] {
        let poolId = pool.id
        var descriptor = FetchDescriptor<Reading>(
            predicate: #Predicate { $0.pool?.id == poolId && $0.createdAt >= from && $0.createdAt <= to },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }
}
