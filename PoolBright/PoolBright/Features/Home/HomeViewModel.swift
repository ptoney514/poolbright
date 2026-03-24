import SwiftUI
import SwiftData

@Observable
@MainActor
final class HomeViewModel {
    var pool: Pool?
    private let readingFreshnessHours: Double = 48

    // MARK: - Read-Only State

    var readinessScore: Int = 0
    var lastScore: Int?
    var weatherSnapshot: WeatherSnapshot?
    var streakResult: StreakResult = .empty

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
        return "Last tested: \(reading.createdAt.timeAgoShort)"
    }

    var isLatestReadingStale: Bool {
        guard let reading = latestReading else { return false }
        return Date().timeIntervalSince(reading.createdAt) > readingFreshnessHours * 3600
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

    var poolStatus: PoolStatus {
        latestReading?.dosageOutput?.status ?? .good
    }

    // Quick-access chemical values
    var fcValue: String { latestReading?.fc?.chemValue ?? "--" }
    var phValue: String { latestReading?.ph?.chemValue ?? "--" }
    var taValue: String { latestReading?.ta?.chemValue ?? "--" }
    var cyaValue: String { latestReading?.cya?.chemValue ?? "--" }

    // MARK: - Streak Computation

    func computeStreak() {
        guard let pool else {
            streakResult = .empty
            readinessScore = 0
            return
        }
        let dates = pool.readings.map(\.createdAt)
        streakResult = TestingStreakCalculator.calculate(readingDates: dates)
        lastScore = pool.latestReading?.readinessScore
        readinessScore = lastScore ?? 0
    }
}
