import Foundation
import SwiftData

enum TreatmentMissionType: String, Codable, CaseIterable, Identifiable {
    case slam
    case stormRecovery = "storm_recovery"
    case cloudyRescue = "cloudy_rescue"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .slam: "SLAM Recovery"
        case .stormRecovery: "Post-Storm Recovery"
        case .cloudyRescue: "Cloudy Water Rescue"
        }
    }
}

enum TreatmentMissionStatus: String, Codable, CaseIterable {
    case active
    case completed
    case paused
    case canceled
}

enum TreatmentMissionPhase: String, Codable, CaseIterable {
    case detect
    case shock
    case hold
    case clear
    case verify
    case complete

    var label: String {
        switch self {
        case .detect: "Detect"
        case .shock: "Shock"
        case .hold: "Hold"
        case .clear: "Clear"
        case .verify: "Verify"
        case .complete: "Complete"
        }
    }
}

enum MissionEventKind: String, Codable, CaseIterable {
    case missionStarted = "mission_started"
    case testLogged = "test_logged"
    case chemicalAdded = "chemical_added"
    case note = "note"
    case phaseAdvanced = "phase_advanced"
    case missionCompleted = "mission_completed"
}

@Model
final class TreatmentMission {
    var id: UUID
    var poolId: UUID
    var typeRaw: String
    var statusRaw: String
    var phaseRaw: String
    var title: String
    var summary: String
    var aiCoachMessage: String
    var targetOutcome: String
    var confidenceScore: Int
    var startedAt: Date
    var nextCheckAt: Date?
    var completedAt: Date?
    var updatedAt: Date

    @Relationship(deleteRule: .cascade, inverse: \TreatmentMissionEvent.mission)
    var events: [TreatmentMissionEvent] = []

    init(
        id: UUID = UUID(),
        poolId: UUID,
        type: TreatmentMissionType,
        status: TreatmentMissionStatus = .active,
        phase: TreatmentMissionPhase = .detect,
        title: String,
        summary: String,
        aiCoachMessage: String,
        targetOutcome: String,
        confidenceScore: Int = 60,
        startedAt: Date = Date(),
        nextCheckAt: Date? = nil,
        completedAt: Date? = nil
    ) {
        self.id = id
        self.poolId = poolId
        self.typeRaw = type.rawValue
        self.statusRaw = status.rawValue
        self.phaseRaw = phase.rawValue
        self.title = title
        self.summary = summary
        self.aiCoachMessage = aiCoachMessage
        self.targetOutcome = targetOutcome
        self.confidenceScore = confidenceScore
        self.startedAt = startedAt
        self.nextCheckAt = nextCheckAt
        self.completedAt = completedAt
        self.updatedAt = Date()
    }

    var type: TreatmentMissionType {
        get { TreatmentMissionType(rawValue: typeRaw) ?? .slam }
        set { typeRaw = newValue.rawValue }
    }

    var status: TreatmentMissionStatus {
        get { TreatmentMissionStatus(rawValue: statusRaw) ?? .active }
        set { statusRaw = newValue.rawValue }
    }

    var phase: TreatmentMissionPhase {
        get { TreatmentMissionPhase(rawValue: phaseRaw) ?? .detect }
        set { phaseRaw = newValue.rawValue }
    }
}

@Model
final class TreatmentMissionEvent {
    var id: UUID
    var mission: TreatmentMission?
    var poolId: UUID
    var readingId: UUID?
    var kindRaw: String
    var title: String
    var detail: String
    var aiReason: String
    var createdAt: Date
    var dueAt: Date?
    var completedAt: Date?

    init(
        id: UUID = UUID(),
        mission: TreatmentMission? = nil,
        poolId: UUID,
        readingId: UUID? = nil,
        kind: MissionEventKind,
        title: String,
        detail: String,
        aiReason: String = "",
        createdAt: Date = Date(),
        dueAt: Date? = nil,
        completedAt: Date? = nil
    ) {
        self.id = id
        self.mission = mission
        self.poolId = poolId
        self.readingId = readingId
        self.kindRaw = kind.rawValue
        self.title = title
        self.detail = detail
        self.aiReason = aiReason
        self.createdAt = createdAt
        self.dueAt = dueAt
        self.completedAt = completedAt
    }

    var kind: MissionEventKind {
        get { MissionEventKind(rawValue: kindRaw) ?? .note }
        set { kindRaw = newValue.rawValue }
    }
}
