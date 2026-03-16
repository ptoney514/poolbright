import Foundation
import SwiftData

@MainActor
final class ChemicalLogRepository {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func fetchForPool(_ pool: Pool, limit: Int? = nil) -> [ChemicalLog] {
        let poolId = pool.id
        var descriptor = FetchDescriptor<ChemicalLog>(
            predicate: #Predicate { $0.pool?.id == poolId },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        if let limit {
            descriptor.fetchLimit = limit
        }
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    func fetchByChemicalType(_ pool: Pool, type: ChemicalType, limit: Int? = nil) -> [ChemicalLog] {
        let poolId = pool.id
        let typeRaw = type.rawValue
        var descriptor = FetchDescriptor<ChemicalLog>(
            predicate: #Predicate { $0.pool?.id == poolId && $0.chemicalTypeRaw == typeRaw },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        if let limit {
            descriptor.fetchLimit = limit
        }
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    func save(_ log: ChemicalLog) {
        modelContext.insert(log)
        try? modelContext.save()
    }

    func delete(_ log: ChemicalLog) {
        modelContext.delete(log)
        try? modelContext.save()
    }
}
