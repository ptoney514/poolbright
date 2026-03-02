import Foundation

protocol CloudSyncAPI {
    func createPool(_ pool: CreatePoolRequest) async throws -> APIPool
    func updatePool(poolId: String, pool: UpdatePoolRequest) async throws -> APIPool
    func deletePool(poolId: String) async throws
    func fetchPools() async throws -> [APIPool]

    func createReading(poolId: String, reading: CreateReadingRequest) async throws -> APIReading
    func updateReading(readingId: String, update: UpdateReadingRequest) async throws -> APIReading
    func fetchReadings(poolId: String, page: Int, limit: Int) async throws -> PaginatedReadings
}

extension APIClient: CloudSyncAPI {}
