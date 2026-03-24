import Foundation
import SwiftData

/// Centralizes mission fetch logic used by TestChatViewModel and InsightsView.
@MainActor
enum MissionRepository {

    /// Fetch the active SLAM mission for a pool, if any.
    static func fetchActiveMission(for pool: Pool, in context: ModelContext) -> TreatmentMission? {
        let poolId = pool.id
        let slamRaw = TreatmentMissionType.slam.rawValue
        let activeRaw = TreatmentMissionStatus.active.rawValue

        let descriptor = FetchDescriptor<TreatmentMission>(
            predicate: #Predicate { mission in
                mission.poolId == poolId &&
                mission.typeRaw == slamRaw &&
                mission.statusRaw == activeRaw
            },
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )

        return (try? context.fetch(descriptor))?.first
    }

    /// Fetch recent events for a mission, filtered by pool and mission ID.
    static func fetchRecentEvents(
        for mission: TreatmentMission,
        in context: ModelContext,
        limit: Int = 3
    ) -> [TreatmentMissionEvent] {
        let poolId = mission.poolId
        let descriptor = FetchDescriptor<TreatmentMissionEvent>(
            predicate: #Predicate { event in
                event.poolId == poolId
            },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )

        let poolEvents = (try? context.fetch(descriptor)) ?? []
        let missionId = mission.id
        return poolEvents
            .filter { $0.mission?.id == missionId }
            .prefix(limit)
            .map { $0 }
    }

    /// Icon for a mission event kind.
    static func eventIcon(_ kind: MissionEventKind) -> String {
        switch kind {
        case .missionStarted: "flag.fill"
        case .testLogged: "testtube.2"
        case .chemicalAdded: "drop.fill"
        case .note: "note.text"
        case .phaseAdvanced: "arrow.triangle.2.circlepath"
        case .missionCompleted: "checkmark.seal.fill"
        }
    }
}
