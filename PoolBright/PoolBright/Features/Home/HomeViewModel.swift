import SwiftUI
import SwiftData

@Observable
@MainActor
final class HomeViewModel {
    var pool: Pool?
    var showingTestSheet = false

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

    var poolStatus: PoolStatus {
        latestReading?.dosageOutput?.status ?? .good
    }

    var statusSummary: String {
        latestReading?.dosageOutput?.summary ?? "Test your water to see your pool's status."
    }

    var pendingActions: [DosageAction] {
        latestReading?.dosageOutput?.actions ?? []
    }

    var whatIsGood: [String] {
        latestReading?.dosageOutput?.whatIsGood ?? []
    }

    // Quick-access chemical values
    var fcValue: String { latestReading?.fc?.chemValue ?? "--" }
    var phValue: String { latestReading?.ph?.chemValue ?? "--" }
    var taValue: String { latestReading?.ta?.chemValue ?? "--" }
    var cyaValue: String { latestReading?.cya?.chemValue ?? "--" }
    var chValue: String { latestReading?.ch?.chemValue ?? "--" }
    var saltValue: String { latestReading?.salt?.chemValue ?? "--" }
}
