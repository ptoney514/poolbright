import Foundation
import SwiftData
import SwiftUI

/// ViewModel for the History tab -- queries readings from SwiftData.
@MainActor @Observable
final class HistoryViewModel {
    var readings: [Reading] = []
    var selectedFilter: HistoryFilter = .all
    var searchText: String = ""

    private let pool: Pool
    var poolId: UUID { pool.id }

    init(pool: Pool) {
        self.pool = pool
        refresh()
    }

    func refresh() {
        let sorted = pool.readings.sorted { $0.createdAt > $1.createdAt }
        readings = applyFilter(sorted)
    }

    private func applyFilter(_ input: [Reading]) -> [Reading] {
        var result = input

        switch selectedFilter {
        case .all:
            break
        case .good:
            result = result.filter { $0.dosageOutput?.status == .good }
        case .attention:
            result = result.filter { $0.dosageOutput?.status == .attention }
        case .urgent:
            result = result.filter { $0.dosageOutput?.status == .urgent }
        }

        if !searchText.isEmpty {
            result = result.filter { reading in
                reading.dosageOutput?.summary.localizedCaseInsensitiveContains(searchText) == true
            }
        }

        return result
    }

    /// Groups readings by day for section headers.
    var groupedByDay: [(String, [Reading])] {
        let grouped = Dictionary(grouping: readings) { reading in
            reading.dayFormatted
        }
        return grouped.sorted { $0.key > $1.key }
    }

    func deleteReading(_ reading: Reading, context: ModelContext) {
        context.delete(reading)
        try? context.save()
        refresh()
    }
}

// MARK: - Filter

enum HistoryFilter: String, CaseIterable {
    case all = "All"
    case good = "Good"
    case attention = "Attention"
    case urgent = "Urgent"

    var icon: String {
        switch self {
        case .all: "line.3.horizontal.decrease.circle"
        case .good: "checkmark.circle.fill"
        case .attention: "exclamationmark.triangle.fill"
        case .urgent: "xmark.octagon.fill"
        }
    }
}
