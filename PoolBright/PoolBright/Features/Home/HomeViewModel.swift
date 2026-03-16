import SwiftUI
import SwiftData

@Observable
@MainActor
final class HomeViewModel {
    var pool: Pool?
    var showingTestSheet = false
    private let readingFreshnessHours: Double = 48

    // MARK: - V7 Testing Co-Pilot State

    var activeSession = ActiveTestingSession()
    var evaluations: [ChemicalType: EvaluationResult] = [:]
    var readinessScore: Int = 0
    var lastScore: Int?
    var suggestion: SuggestionResult?
    var weatherSnapshot: WeatherSnapshot?
    var streakResult: StreakResult = .empty
    private var evaluationTask: Task<Void, Never>?

    var poolName: String {
        pool?.name ?? "My Pool"
    }

    var volumeFormatted: String {
        pool?.volumeFormatted ?? "--"
    }

    var sanitizerLabel: String {
        pool?.sanitizer.label ?? "Unknown"
    }

    var latestReading: Reading? {
        pool?.latestReading
    }

    var hasReadings: Bool {
        guard let pool else { return false }
        return !pool.readings.isEmpty
    }

    var lastTestedText: String {
        guard let reading = latestReading else {
            return "No tests yet"
        }
        return reading.createdAt.timeAgoShort
    }

    var isLatestReadingStale: Bool {
        guard let reading = latestReading else { return false }
        return Date().timeIntervalSince(reading.createdAt) > readingFreshnessHours * 3600
    }

    var statusCardTitle: String {
        isLatestReadingStale ? "Last Reading" : "Pool Status"
    }

    var staleReferenceText: String? {
        guard let reading = latestReading, isLatestReadingStale else { return nil }
        return "Captured \(reading.createdAt.timeAgoShort)"
    }

    var poolStatus: PoolStatus {
        latestReading?.dosageOutput?.status ?? .good
    }

    var statusSummary: String {
        guard let reading = latestReading else {
            return "Test your water to see your pool's status."
        }

        if isLatestReadingStale {
            return "Last analysis is from \(reading.createdAt.relativeDescription). Run a fresh test for current recommendations."
        }

        return reading.dosageOutput?.summary ?? "Test your water to see your pool's status."
    }

    var pendingActions: [DosageAction] {
        guard !isLatestReadingStale else { return [] }
        return latestReading?.dosageOutput?.actions ?? []
    }

    var whatIsGood: [String] {
        guard !isLatestReadingStale else { return [] }
        return latestReading?.dosageOutput?.whatIsGood ?? []
    }

    // Quick-access chemical values
    var fcValue: String { latestReading?.fc?.chemValue ?? "--" }
    var phValue: String { latestReading?.ph?.chemValue ?? "--" }
    var taValue: String { latestReading?.ta?.chemValue ?? "--" }
    var cyaValue: String { latestReading?.cya?.chemValue ?? "--" }
    var chValue: String { latestReading?.ch?.chemValue ?? "--" }
    var saltValue: String { latestReading?.salt?.chemValue ?? "--" }

    // MARK: - V7 Evaluation Levels

    var evaluationLevels: [ChemicalType: EvaluationLevel] {
        evaluations.mapValues(\.level)
    }

    // MARK: - V7 Debounced Evaluation

    func onInputChanged() {
        evaluationTask?.cancel()
        evaluationTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            self?.evaluateAll()
        }
    }

    private func evaluateAll() {
        let readings = activeSession.parsedReadings
        guard !readings.isEmpty else {
            evaluations = [:]
            readinessScore = 0
            suggestion = nil
            return
        }

        let context = EvaluationContext(
            readings: readings,
            weather: weatherSnapshot,
            poolGallons: pool?.volumeGallons ?? 15000
        )

        evaluations = ChemicalEvaluationEngine.evaluateAll(context: context)
        readinessScore = ReadinessScoreCalculator.calculate(evaluations: evaluations)
        suggestion = TestingSuggestionEngine.suggest(readings: readings, evaluations: evaluations)
    }

    // MARK: - V7 Streak Computation

    func computeStreak() {
        guard let pool else {
            streakResult = .empty
            return
        }
        let dates = pool.readings.map(\.createdAt)
        streakResult = TestingStreakCalculator.calculate(readingDates: dates)
        lastScore = pool.latestReading?.readinessScore
    }
}
