import Foundation

enum MissionShareLinkBuilder {
    private static let shareBaseURL = "https://poolbright.app/share/mission"
    private static let iso8601Formatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()

    static func makeReadOnlyShareURL(
        poolName: String,
        mission: TreatmentMission,
        latestEvent: TreatmentMissionEvent?
    ) -> URL? {
        guard var components = URLComponents(string: shareBaseURL) else { return nil }

        var queryItems: [URLQueryItem] = [
            URLQueryItem(name: "pool", value: clipped(poolName, limit: 80)),
            URLQueryItem(name: "mission_id", value: mission.id.uuidString),
            URLQueryItem(name: "mission_type", value: mission.type.rawValue),
            URLQueryItem(name: "status", value: mission.status.rawValue),
            URLQueryItem(name: "phase", value: mission.phase.rawValue),
            URLQueryItem(name: "title", value: clipped(mission.title, limit: 100)),
            URLQueryItem(name: "summary", value: clipped(mission.summary, limit: 200)),
            URLQueryItem(name: "coach", value: clipped(mission.aiCoachMessage, limit: 180)),
            URLQueryItem(name: "confidence", value: String(mission.confidenceScore)),
            URLQueryItem(name: "updated_at", value: iso8601Formatter.string(from: mission.updatedAt))
        ]

        if let nextCheckAt = mission.nextCheckAt {
            queryItems.append(
                URLQueryItem(name: "next_check_at", value: iso8601Formatter.string(from: nextCheckAt))
            )
        }

        if let latestEvent {
            queryItems.append(URLQueryItem(name: "last_event", value: latestEvent.kind.rawValue))
            queryItems.append(URLQueryItem(name: "last_event_title", value: clipped(latestEvent.title, limit: 100)))
            queryItems.append(URLQueryItem(name: "last_event_at", value: iso8601Formatter.string(from: latestEvent.createdAt)))
        }

        components.queryItems = queryItems
        return components.url
    }

    private static func clipped(_ text: String?, limit: Int) -> String? {
        guard let text else { return nil }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if trimmed.count <= limit {
            return trimmed
        }
        return String(trimmed.prefix(limit))
    }
}

