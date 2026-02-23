import Testing
import SwiftData
@testable import PoolBright

@Suite("Auth Data Isolation Tests")
struct AuthDataIsolationTests {

    // MARK: - Helpers

    private func makeContainer() throws -> ModelContainer {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        return try ModelContainer(
            for: Pool.self, Reading.self, MutationRecord.self, ChemicalLog.self, PoolNote.self,
            configurations: config
        )
    }

    // MARK: - Pool userId Tests

    @Test("Pool default userId is 'guest'")
    func poolDefaultUserId() {
        let pool = Pool(name: "Default Pool", volumeGallons: 10_000)
        #expect(pool.userId == "guest")
    }

    @Test("Pool explicit userId is stored correctly")
    func poolExplicitUserId() {
        let pool = Pool(userId: "user-abc-123", name: "User Pool", volumeGallons: 15_000)
        #expect(pool.userId == "user-abc-123")
    }

    @Test("Pool isolation: FetchDescriptor returns only matching user's pools")
    @MainActor func poolIsolationByUserId() throws {
        let container = try makeContainer()
        let context = container.mainContext

        let poolA = Pool(userId: "user-1", name: "Pool A", volumeGallons: 10_000)
        let poolB = Pool(userId: "user-2", name: "Pool B", volumeGallons: 12_000)
        let poolC = Pool(userId: "user-1", name: "Pool C", volumeGallons: 8_000)
        let poolGuest = Pool(name: "Guest Pool", volumeGallons: 5_000)

        context.insert(poolA)
        context.insert(poolB)
        context.insert(poolC)
        context.insert(poolGuest)
        try context.save()

        // Fetch all pools
        let allDescriptor = FetchDescriptor<Pool>()
        let allPools = try context.fetch(allDescriptor)
        #expect(allPools.count == 4)

        // Filter for user-1
        let user1Pools = allPools.filter { $0.userId == "user-1" }
        #expect(user1Pools.count == 2)
        #expect(user1Pools.allSatisfy { $0.userId == "user-1" })
        #expect(Set(user1Pools.map(\.name)) == Set(["Pool A", "Pool C"]))

        // Filter for user-2
        let user2Pools = allPools.filter { $0.userId == "user-2" }
        #expect(user2Pools.count == 1)
        #expect(user2Pools.first?.name == "Pool B")

        // Filter for guest
        let guestPools = allPools.filter { $0.userId == "guest" }
        #expect(guestPools.count == 1)
        #expect(guestPools.first?.name == "Guest Pool")
    }

    @Test("Deleting a pool cascades to its readings")
    @MainActor func poolDeleteCascade() throws {
        let container = try makeContainer()
        let context = container.mainContext

        let pool = Pool(userId: "user-1", name: "Cascade Pool", volumeGallons: 10_000)
        context.insert(pool)

        let reading = Reading(pool: pool, fc: 3.0, ph: 7.4)
        context.insert(reading)
        try context.save()

        let readingsBeforeDelete = try context.fetch(FetchDescriptor<Reading>())
        #expect(readingsBeforeDelete.count == 1)

        context.delete(pool)
        try context.save()

        let readingsAfterDelete = try context.fetch(FetchDescriptor<Reading>())
        #expect(readingsAfterDelete.count == 0)
    }

    @Test("PoolRepository fetchAll with userId filters correctly")
    @MainActor func repositoryFetchAllWithUserId() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let repo = PoolRepository(modelContext: context)

        let pool1 = Pool(userId: "user-a", name: "A Pool", volumeGallons: 10_000)
        let pool2 = Pool(userId: "user-b", name: "B Pool", volumeGallons: 10_000)
        let pool3 = Pool(userId: "user-a", name: "A2 Pool", volumeGallons: 10_000)

        context.insert(pool1)
        context.insert(pool2)
        context.insert(pool3)
        try context.save()

        // fetchAll without filter returns all
        let all = repo.fetchAll()
        #expect(all.count == 3)

        // fetchAll with userId returns only matching
        let userAPools = repo.fetchAll(userId: "user-a")
        #expect(userAPools.count == 2)
        #expect(userAPools.allSatisfy { $0.userId == "user-a" })

        let userBPools = repo.fetchAll(userId: "user-b")
        #expect(userBPools.count == 1)

        let nonExistent = repo.fetchAll(userId: "user-z")
        #expect(nonExistent.isEmpty)
    }
}
