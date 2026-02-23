import WidgetKit
import SwiftUI

// MARK: - Timeline Entry

struct PoolEntry: TimelineEntry {
    let date: Date
    let poolName: String
    let status: String // PoolStatus raw value: "good", "attention", "urgent"
    let lastFC: Double?
    let lastPH: Double?
    let lastTestedDate: Date?
}

// MARK: - Timeline Provider

struct PoolTimelineProvider: TimelineProvider {
    private let defaults = UserDefaults(suiteName: "group.com.poolbright.shared")

    func placeholder(in context: Context) -> PoolEntry {
        PoolEntry(
            date: Date(),
            poolName: "My Pool",
            status: "good",
            lastFC: 3.0,
            lastPH: 7.4,
            lastTestedDate: Date()
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (PoolEntry) -> Void) {
        completion(currentEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PoolEntry>) -> Void) {
        let entry = currentEntry()
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date()
        let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
        completion(timeline)
    }

    private func currentEntry() -> PoolEntry {
        let userId = defaults?.string(forKey: "activeUserId") ?? "guest"
        let poolName = defaults?.string(forKey: "\(userId).widgetPoolName") ?? "My Pool"
        let status = defaults?.string(forKey: "\(userId).widgetPoolStatus") ?? "good"
        let lastFC = defaults?.object(forKey: "\(userId).widgetLastFC") as? Double
        let lastPH = defaults?.object(forKey: "\(userId).widgetLastPH") as? Double
        let lastTestedInterval = defaults?.object(forKey: "\(userId).widgetLastTestedDate") as? TimeInterval
        let lastTestedDate = lastTestedInterval.map { Date(timeIntervalSince1970: $0) }

        return PoolEntry(
            date: Date(),
            poolName: poolName,
            status: status,
            lastFC: lastFC,
            lastPH: lastPH,
            lastTestedDate: lastTestedDate
        )
    }
}

// MARK: - Widget Configuration

@main
struct PoolBrightWidget: Widget {
    let kind: String = "PoolBrightWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PoolTimelineProvider()) { entry in
            PoolStatusWidgetView(entry: entry)
        }
        .configurationDisplayName("Pool Status")
        .description("See your pool's current status at a glance.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
