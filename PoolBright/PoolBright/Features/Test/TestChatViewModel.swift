import Foundation
import SwiftData
import SwiftUI

/// Drives the guided test chat as a finite state machine.
/// Each state collects one reading value; no LLM is involved.
@MainActor @Observable
final class TestChatViewModel {

    // MARK: - Published State

    var messages: [ChatMessage] = []
    var inputText: String = ""
    var chatState: ChatState = .idle
    var isInputDisabled: Bool = true
    var currentDosageOutput: DosageOutput?
    var activeSlamMission: TreatmentMission?
    var missionEvents: [TreatmentMissionEvent] = []

    // MARK: - Collected Readings

    private var fc: Double?
    private var ph: Double?
    private var ta: Double?
    private var cya: Double?
    private var waterClarity: WaterClarity?
    private var userRating: Int?
    private var userFeedback: String?

    // MARK: - Dependencies

    private let pool: Pool
    private let modelContext: ModelContext

    init(pool: Pool, modelContext: ModelContext) {
        self.pool = pool
        self.modelContext = modelContext
        refreshMissionState()
    }

    // MARK: - Actions

    func startTest() {
        messages.removeAll()
        fc = nil
        ph = nil
        ta = nil
        cya = nil
        waterClarity = nil
        userRating = nil
        userFeedback = nil
        currentDosageOutput = nil
        transition(to: .askFC)
    }

    func send() {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        appendUserMessage(text)
        inputText = ""
        processInput(text)
    }

    func logMissionChemicalAdded() {
        guard let mission = activeSlamMission else { return }
        recordMissionEvent(
            mission: mission,
            kind: .chemicalAdded,
            title: "Shock Dose Added",
            detail: "User logged a chemical addition during SLAM hold."
        )
        mission.phase = .hold
        mission.aiCoachMessage = "Good move. Keep circulation running and retest again in about 1-2 hours."
        mission.nextCheckAt = Date().addingTimeInterval(2 * 60 * 60)
        mission.updatedAt = Date()
        try? modelContext.save()
        appendAIMessage("Logged. Keep filtering continuously, then retest in 1-2 hours.")
        refreshMissionState()
    }

    func launchRetestFlowFromMission() {
        guard activeSlamMission != nil else { return }

        fc = nil
        ph = nil
        ta = nil
        cya = nil
        waterClarity = nil
        userRating = nil
        userFeedback = nil
        currentDosageOutput = nil

        appendAIMessage("Let's run the next checkpoint test for your mission.")
        transition(to: .askFC)
    }

    func completeMissionFromTest() {
        guard let mission = activeSlamMission else { return }
        mission.status = .completed
        mission.phase = .complete
        mission.completedAt = Date()
        mission.nextCheckAt = nil
        mission.updatedAt = Date()
        mission.confidenceScore = max(mission.confidenceScore, 90)
        mission.aiCoachMessage = "Mission completed. Maintain normal FC targets and run a verification test tomorrow."
        recordMissionEvent(
            mission: mission,
            kind: .missionCompleted,
            title: "Mission Completed",
            detail: "User marked the SLAM mission complete."
        )
        try? modelContext.save()
        appendAIMessage("Nice work. SLAM mission marked complete. Keep your normal maintenance cadence.")
        refreshMissionState()
    }

    var hasActiveMission: Bool {
        activeSlamMission != nil
    }

    var missionPhaseLabel: String {
        activeSlamMission?.phase.label ?? "None"
    }

    var missionProgress: Double {
        guard let phase = activeSlamMission?.phase else { return 0 }
        switch phase {
        case .detect: return 0.15
        case .shock: return 0.35
        case .hold: return 0.55
        case .clear: return 0.72
        case .verify: return 0.9
        case .complete: return 1.0
        }
    }

    var missionNextCheckText: String {
        guard let nextCheck = activeSlamMission?.nextCheckAt else {
            return "Set by latest recommendation"
        }
        return nextCheck.relativeDescription
    }

    var missionHeaderText: String {
        activeSlamMission?.title ?? "No Active Mission"
    }

    var missionCoachText: String {
        activeSlamMission?.aiCoachMessage ?? "Run a test to evaluate your water and start a guided mission."
    }

    var readOnlyMissionShareURL: URL? {
        guard let mission = activeSlamMission else { return nil }
        return MissionShareLinkBuilder.makeReadOnlyShareURL(
            poolName: pool.name,
            mission: mission,
            latestEvent: missionEvents.first
        )
    }

    // MARK: - FSM Transitions

    private func transition(to state: ChatState) {
        chatState = state
        isInputDisabled = (state == .idle || state == .generating || state == .showResults)

        switch state {
        case .generating:
            appendAIMessage(state.prompt)
            generate()
        case .showResults:
            // Results shown via RecommendationCardView embedded in the message
            break
        default:
            appendAIMessage(state.prompt)
        }
    }

    private func processInput(_ text: String) {
        switch chatState {
        case .askFC:
            fc = InputParser.parse(text)
            if fc == nil && !InputParser.canSkip(input: text) {
                appendAIMessage("I didn't catch that. Enter a number like 3.5, or type \"skip\".")
                return
            }
            transition(to: .askPH)

        case .askPH:
            ph = InputParser.parse(text)
            if ph == nil && !InputParser.canSkip(input: text) {
                appendAIMessage("Please enter a pH value like 7.4, or type \"skip\".")
                return
            }
            transition(to: .askTA)

        case .askTA:
            ta = InputParser.parse(text)
            if ta == nil && !InputParser.canSkip(input: text) {
                appendAIMessage("Please enter a TA value in ppm like 80, or type \"skip\".")
                return
            }
            transition(to: .askCYA)

        case .askCYA:
            cya = InputParser.parse(text)
            if cya == nil && !InputParser.canSkip(input: text) {
                appendAIMessage("Please enter a CYA value in ppm like 40, or type \"skip\".")
                return
            }
            transition(to: .askClarity)

        case .askClarity:
            let lower = text.lowercased().trimmingCharacters(in: .whitespaces)
            if let clarity = WaterClarity(rawValue: lower) {
                waterClarity = clarity
                transition(to: .generating)
            } else if InputParser.canSkip(input: text) {
                waterClarity = nil
                transition(to: .generating)
            } else {
                appendAIMessage("Please choose: clear, hazy, cloudy, or green.")
            }

        case .askFeedback:
            if let rating = InputParser.parse(text), rating >= 1, rating <= 5 {
                userRating = Int(rating)
            } else {
                userFeedback = text
            }
            saveFeedback()
            appendAIMessage("Thanks for your feedback! Your reading has been saved.")
            chatState = .idle
            isInputDisabled = true

        default:
            break
        }
    }

    // MARK: - Generation

    private func generate() {
        Task {
            try await Task.sleep(for: .seconds(1.5))

            let reading = Reading(
                pool: pool,
                fc: fc,
                ph: ph,
                ta: ta,
                cya: cya,
                waterClarity: waterClarity
            )

            let output = DosageEngine.calculate(pool: pool, reading: reading)
            reading.dosageOutput = output
            currentDosageOutput = output

            modelContext.insert(reading)
            do {
                try modelContext.save()
                ObservabilityService.shared.track(
                    AnalyticsEvent.readingLogged,
                    properties: [
                        "pool_type": pool.poolType,
                        "status": output.status.rawValue
                    ]
                )
            } catch {
                ObservabilityService.shared.capture(
                    error: error,
                    context: ["scope": "reading_save"]
                )
            }

            WidgetDataManager.update(pool: pool, reading: reading)
            HapticManager.notification(.success)

            // Queue backend sync for Pro accounts; sync manager flushes immediately when online.
            if AuthManager.shared.isAuthenticated,
               EntitlementManager.shared.hasAccess(to: .cloudSync),
               let serverId = pool.serverId {
                let readingRequest = CreateReadingRequest(
                    fc: fc,
                    ph: ph,
                    ta: ta,
                    cya: cya,
                    ch: nil,
                    tempF: nil,
                    waterClarity: waterClarity?.rawValue,
                    dosageOutput: nil,
                    userRating: nil,
                    userFeedback: nil
                )
                let payload = CreateReadingSyncPayload(
                    localReadingId: reading.id,
                    serverPoolId: serverId,
                    request: readingRequest
                )
                SyncManager.shared.queueMutation(
                    entityType: "reading",
                    entityId: reading.id,
                    operation: "create",
                    payload: payload,
                    modelContext: modelContext
                )
            }

            updateMissionStateAfterReading(reading: reading, output: output)

            appendAIMessage(
                "Here are your results!",
                dosageOutput: output
            )
            transition(to: .askFeedback)
        }
    }

    // MARK: - Feedback

    private func saveFeedback() {
        guard let latest = pool.readings.sorted(by: { $0.createdAt > $1.createdAt }).first else { return }
        latest.userRating = userRating
        latest.userFeedback = userFeedback
        do {
            try modelContext.save()
        } catch {
            ObservabilityService.shared.capture(
                error: error,
                context: ["scope": "reading_feedback_save"]
            )
        }

        if AuthManager.shared.isAuthenticated,
           EntitlementManager.shared.hasAccess(to: .cloudSync),
           let serverReadingId = latest.serverId,
           !serverReadingId.isEmpty {
            let update = UpdateReadingRequest(userRating: userRating, userFeedback: userFeedback)
            let payload = UpdateReadingSyncPayload(serverReadingId: serverReadingId, request: update)
            SyncManager.shared.queueMutation(
                entityType: "reading",
                entityId: latest.id,
                operation: "update",
                payload: payload,
                modelContext: modelContext
            )
        }
    }

    // MARK: - Helpers

    private func appendUserMessage(_ text: String) {
        messages.append(ChatMessage(text: text, isUser: true))
    }

    private func appendAIMessage(_ text: String, dosageOutput: DosageOutput? = nil) {
        messages.append(ChatMessage(text: text, isUser: false, dosageOutput: dosageOutput))
    }

    // MARK: - Mission Lifecycle

    private func refreshMissionState() {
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

        activeSlamMission = (try? modelContext.fetch(descriptor))?.first

        guard let mission = activeSlamMission else {
            missionEvents = []
            return
        }

        let eventDescriptor = FetchDescriptor<TreatmentMissionEvent>(
            predicate: #Predicate { event in
                event.poolId == poolId
            },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )

        let allPoolEvents = (try? modelContext.fetch(eventDescriptor)) ?? []
        missionEvents = allPoolEvents
            .filter { $0.mission?.id == mission.id }
            .prefix(6)
            .map { $0 }
    }

    private func updateMissionStateAfterReading(reading: Reading, output: DosageOutput) {
        let shouldActivateSLAM =
            reading.waterClarity == .green ||
            output.summary.localizedCaseInsensitiveContains("slam")

        if shouldActivateSLAM {
            let mission = ensureActiveSLAMMission(using: output)
            mission.phase = reading.waterClarity == .green ? .shock : .hold
            mission.summary = "Aggressive oxidation plan active. Maintain shock FC level and retest frequently."
            mission.aiCoachMessage = "Stay consistent with shock dosing and circulation. Aim for clearer water on each checkpoint."
            mission.nextCheckAt = Date().addingTimeInterval(2 * 60 * 60)
            mission.confidenceScore = max(35, min(80, mission.confidenceScore + 4))
            mission.updatedAt = Date()
            recordMissionEvent(
                mission: mission,
                kind: .testLogged,
                title: "SLAM Checkpoint Logged",
                detail: "Urgent reading captured: \(output.summary)",
                readingId: reading.id,
                dueAt: mission.nextCheckAt
            )
            try? modelContext.save()
            refreshMissionState()
            return
        }

        guard let mission = activeSlamMission else { return }

        let previousPhase = mission.phase

        if output.status == .good && reading.waterClarity == .clear {
            mission.phase = .verify
            mission.summary = "Water is now clear and chemistry is stabilizing. Run one verification checkpoint."
            mission.aiCoachMessage = "You're close. Keep filtration steady and run a verification test within 12-24 hours."
            mission.nextCheckAt = Date().addingTimeInterval(12 * 60 * 60)
            mission.confidenceScore = max(mission.confidenceScore, 85)
        } else if output.status == .attention {
            mission.phase = .clear
            mission.summary = "Recovery is in progress. Continue hold-level maintenance and monitor clarity."
            mission.aiCoachMessage = "Progress is visible. Keep your retest cadence tight and avoid over-correcting."
            mission.nextCheckAt = Date().addingTimeInterval(3 * 60 * 60)
            mission.confidenceScore = max(mission.confidenceScore, 68)
        } else {
            mission.phase = .hold
            mission.summary = "Maintain SLAM level and filtration until visible clarity improves."
            mission.aiCoachMessage = "Stay on mission. Consistency beats one-time heavy dosing."
            mission.nextCheckAt = Date().addingTimeInterval(2 * 60 * 60)
            mission.confidenceScore = max(mission.confidenceScore, 55)
        }

        mission.updatedAt = Date()

        recordMissionEvent(
            mission: mission,
            kind: .testLogged,
            title: "Mission Checkpoint Logged",
            detail: output.summary,
            readingId: reading.id,
            dueAt: mission.nextCheckAt
        )

        if previousPhase != mission.phase {
            recordMissionEvent(
                mission: mission,
                kind: .phaseAdvanced,
                title: "Phase Updated",
                detail: "Mission advanced to \(mission.phase.label)."
            )
        }

        try? modelContext.save()
        refreshMissionState()
    }

    private func ensureActiveSLAMMission(using output: DosageOutput) -> TreatmentMission {
        if let activeSlamMission {
            return activeSlamMission
        }

        let mission = TreatmentMission(
            poolId: pool.id,
            type: .slam,
            status: .active,
            phase: .shock,
            title: "SLAM Recovery Mission",
            summary: "Green water detected. Starting structured SLAM checkpoints.",
            aiCoachMessage: "Prioritize shock FC target, keep filtration running, and retest every 1-2 hours.",
            targetOutcome: "Clear water with stable FC hold and successful verification checkpoint.",
            confidenceScore: 40,
            startedAt: Date(),
            nextCheckAt: Date().addingTimeInterval(2 * 60 * 60)
        )
        modelContext.insert(mission)

        recordMissionEvent(
            mission: mission,
            kind: .missionStarted,
            title: "SLAM Mission Started",
            detail: output.summary,
            dueAt: mission.nextCheckAt
        )

        return mission
    }

    private func recordMissionEvent(
        mission: TreatmentMission,
        kind: MissionEventKind,
        title: String,
        detail: String,
        readingId: UUID? = nil,
        dueAt: Date? = nil
    ) {
        let event = TreatmentMissionEvent(
            mission: mission,
            poolId: pool.id,
            readingId: readingId,
            kind: kind,
            title: title,
            detail: detail,
            aiReason: mission.aiCoachMessage,
            dueAt: dueAt
        )
        modelContext.insert(event)
    }
}
