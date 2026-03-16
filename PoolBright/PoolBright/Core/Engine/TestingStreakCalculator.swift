import Foundation

struct StreakDot: Hashable, Identifiable {
    let id = UUID()
    let weekStart: Date
    let state: StreakDotState
}

enum StreakDotState: Hashable {
    case full      // Full test (3+ chemicals)
    case partial   // Partial test (1-2 chemicals)
    case empty     // No test that week
}

struct StreakResult: Hashable {
    let dots: [StreakDot]
    let currentStreak: Int
    let testCount: Int

    static let empty = StreakResult(dots: [], currentStreak: 0, testCount: 0)
}

struct TestingStreakCalculator {

    /// Calculate weekly streak dots from reading dates
    /// Shows last 5 weeks (most recent first)
    static func calculate(readingDates: [Date], now: Date = Date()) -> StreakResult {
        let calendar = Calendar.current
        let weeksToShow = 5

        // Generate the last N week-start dates (Sunday)
        var weekStarts: [Date] = []
        for i in 0..<weeksToShow {
            guard let weekStart = calendar.date(byAdding: .weekOfYear, value: -i, to: now) else { continue }
            let startOfWeek = calendar.dateInterval(of: .weekOfYear, for: weekStart)?.start ?? weekStart
            weekStarts.append(startOfWeek)
        }

        // Count readings per week
        var dots: [StreakDot] = []
        for weekStart in weekStarts {
            guard let weekEnd = calendar.date(byAdding: .weekOfYear, value: 1, to: weekStart) else { continue }
            let readingsThisWeek = readingDates.filter { $0 >= weekStart && $0 < weekEnd }.count

            let state: StreakDotState
            if readingsThisWeek >= 3 {
                state = .full
            } else if readingsThisWeek >= 1 {
                state = .partial
            } else {
                state = .empty
            }
            dots.append(StreakDot(weekStart: weekStart, state: state))
        }

        // Current streak: consecutive non-empty weeks from most recent
        var streak = 0
        for dot in dots {
            if dot.state != .empty {
                streak += 1
            } else {
                break
            }
        }

        return StreakResult(
            dots: dots,
            currentStreak: streak,
            testCount: readingDates.count
        )
    }
}
