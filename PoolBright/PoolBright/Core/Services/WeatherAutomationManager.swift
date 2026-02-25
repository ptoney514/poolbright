import Foundation
import UserNotifications

enum WeatherAutomationRule: String, CaseIterable, Codable, Identifiable {
    case rainPrep = "rain_prep"
    case stormHold = "storm_hold"
    case uvWatch = "uv_watch"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .rainPrep: "Rain prep"
        case .stormHold: "Storm hold"
        case .uvWatch: "UV watch"
        }
    }

    var subtitle: String {
        switch self {
        case .rainPrep: "Heads-up when rain dilution risk is detected."
        case .stormHold: "Pause nonessential dosing during storm conditions."
        case .uvWatch: "Watch chlorine burn-off during high UV or heat."
        }
    }

    var icon: String {
        switch self {
        case .rainPrep: "cloud.drizzle.fill"
        case .stormHold: "cloud.bolt.rain.fill"
        case .uvWatch: "sun.max.fill"
        }
    }

    var leadTimeSeconds: TimeInterval {
        switch self {
        case .rainPrep: 20 * 60
        case .stormHold: 10 * 60
        case .uvWatch: 30 * 60
        }
    }
}

struct WeatherAutomationSettings: Codable, Equatable {
    var rainPrepEnabled = false
    var stormHoldEnabled = false
    var uvWatchEnabled = false

    var hasEnabledRules: Bool {
        rainPrepEnabled || stormHoldEnabled || uvWatchEnabled
    }

    func isEnabled(_ rule: WeatherAutomationRule) -> Bool {
        switch rule {
        case .rainPrep: rainPrepEnabled
        case .stormHold: stormHoldEnabled
        case .uvWatch: uvWatchEnabled
        }
    }

    mutating func setEnabled(_ rule: WeatherAutomationRule, enabled: Bool) {
        switch rule {
        case .rainPrep:
            rainPrepEnabled = enabled
        case .stormHold:
            stormHoldEnabled = enabled
        case .uvWatch:
            uvWatchEnabled = enabled
        }
    }
}

struct WeatherAutomationStatus: Equatable {
    let message: String
    let lastEvaluatedAt: Date
    let scheduledCount: Int
    let isError: Bool
}

@MainActor
@Observable
final class WeatherAutomationManager {
    static let shared = WeatherAutomationManager()

    private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined
    private(set) var settingsByPool: [UUID: WeatherAutomationSettings]
    private(set) var statusByPool: [UUID: WeatherAutomationStatus] = [:]
    private(set) var syncingPoolIDs: Set<UUID> = []

    private let defaults: UserDefaults
    private let notificationCenter: UNUserNotificationCenter
    private let weatherService: WeatherService

    private let settingsDefaultsKey = "weather.automation.settings.v1"

    private init(
        defaults: UserDefaults = .standard,
        notificationCenter: UNUserNotificationCenter = .current(),
        weatherService: WeatherService? = nil
    ) {
        self.defaults = defaults
        self.notificationCenter = notificationCenter
        self.weatherService = weatherService ?? WeatherService()
        self.settingsByPool = Self.loadPersistedSettings(defaults: defaults, key: settingsDefaultsKey)

        Task {
            _ = await refreshAuthorizationStatus()
        }
    }

    func settings(for poolID: UUID) -> WeatherAutomationSettings {
        settingsByPool[poolID] ?? WeatherAutomationSettings()
    }

    func status(for poolID: UUID) -> WeatherAutomationStatus? {
        statusByPool[poolID]
    }

    func isSyncing(poolID: UUID) -> Bool {
        syncingPoolIDs.contains(poolID)
    }

    func synchronizeAuthorizationStatus() async {
        _ = await refreshAuthorizationStatus()
    }

    func setRule(_ rule: WeatherAutomationRule, enabled: Bool, for pool: Pool) async {
        var nextSettings = settings(for: pool.id)

        if enabled {
            let granted = await ensureNotificationAuthorization()
            guard granted else {
                statusByPool[pool.id] = WeatherAutomationStatus(
                    message: "Notifications are disabled for PoolBright. Enable them in iOS Settings to turn on this automation.",
                    lastEvaluatedAt: Date(),
                    scheduledCount: 0,
                    isError: true
                )
                return
            }
        }

        nextSettings.setEnabled(rule, enabled: enabled)
        settingsByPool[pool.id] = nextSettings
        persistSettings()

        await refresh(for: pool)
    }

    func refreshAll(for pools: [Pool]) async {
        _ = await refreshAuthorizationStatus()
        for pool in pools where settings(for: pool.id).hasEnabledRules {
            await refresh(for: pool)
        }
    }

    func refresh(for pool: Pool) async {
        syncingPoolIDs.insert(pool.id)
        defer { syncingPoolIDs.remove(pool.id) }

        let currentSettings = settings(for: pool.id)
        let timestamp = Date()

        guard currentSettings.hasEnabledRules else {
            clearScheduledNotifications(for: pool.id)
            statusByPool[pool.id] = WeatherAutomationStatus(
                message: "Enable at least one weather automation to start reminders.",
                lastEvaluatedAt: timestamp,
                scheduledCount: 0,
                isError: false
            )
            return
        }

        guard await ensureNotificationAuthorization() else {
            clearScheduledNotifications(for: pool.id)
            statusByPool[pool.id] = WeatherAutomationStatus(
                message: "Notifications are turned off for PoolBright. Enable them in iOS Settings.",
                lastEvaluatedAt: timestamp,
                scheduledCount: 0,
                isError: true
            )
            return
        }

        guard let latitude = pool.locationLat, let longitude = pool.locationLon else {
            clearScheduledNotifications(for: pool.id)
            statusByPool[pool.id] = WeatherAutomationStatus(
                message: "Add a location to this water body to activate weather automations.",
                lastEvaluatedAt: timestamp,
                scheduledCount: 0,
                isError: true
            )
            return
        }

        await weatherService.fetchWeather(latitude: latitude, longitude: longitude)
        guard let conditions = weatherService.liveConditions(for: latitude, longitude: longitude) else {
            clearScheduledNotifications(for: pool.id)
            statusByPool[pool.id] = WeatherAutomationStatus(
                message: "Couldn't refresh weather right now. We'll try again when the app is active.",
                lastEvaluatedAt: timestamp,
                scheduledCount: 0,
                isError: true
            )
            return
        }

        let requests = makeNotificationRequests(for: pool, settings: currentSettings, conditions: conditions)
        clearScheduledNotifications(for: pool.id)

        do {
            for request in requests {
                try await addNotificationRequest(request)
            }

            let message: String
            if requests.isEmpty {
                message = "No triggers right now. Alerts will queue when weather risk increases."
            } else {
                message = "Queued \(requests.count) weather reminder\(requests.count == 1 ? "" : "s") for \(pool.name)."
            }

            statusByPool[pool.id] = WeatherAutomationStatus(
                message: message,
                lastEvaluatedAt: timestamp,
                scheduledCount: requests.count,
                isError: false
            )
        } catch {
            statusByPool[pool.id] = WeatherAutomationStatus(
                message: "Unable to schedule reminders right now. Please try again.",
                lastEvaluatedAt: timestamp,
                scheduledCount: 0,
                isError: true
            )
        }
    }

    func sendTestNotification(for pool: Pool) async {
        let timestamp = Date()

        guard await ensureNotificationAuthorization() else {
            statusByPool[pool.id] = WeatherAutomationStatus(
                message: "Notifications are disabled for PoolBright. Enable them in iOS Settings.",
                lastEvaluatedAt: timestamp,
                scheduledCount: 0,
                isError: true
            )
            return
        }

        let request = makeTestRequest(for: pool)
        clearTestNotification(for: pool.id)

        do {
            try await addNotificationRequest(request)
            statusByPool[pool.id] = WeatherAutomationStatus(
                message: "Test reminder queued. It should arrive in about 10 seconds.",
                lastEvaluatedAt: timestamp,
                scheduledCount: 1,
                isError: false
            )
        } catch {
            statusByPool[pool.id] = WeatherAutomationStatus(
                message: "Couldn't queue a test reminder. Please try again.",
                lastEvaluatedAt: timestamp,
                scheduledCount: 0,
                isError: true
            )
        }
    }

    func clearAutomation(for poolID: UUID) {
        settingsByPool.removeValue(forKey: poolID)
        statusByPool.removeValue(forKey: poolID)
        persistSettings()
        clearScheduledNotifications(for: poolID)
        clearTestNotification(for: poolID)
    }

    func clearAutomation(for poolIDs: [UUID]) {
        poolIDs.forEach { clearAutomation(for: $0) }
    }

    private func makeNotificationRequests(
        for pool: Pool,
        settings: WeatherAutomationSettings,
        conditions: WeatherConditions
    ) -> [UNNotificationRequest] {
        var requests: [UNNotificationRequest] = []

        for rule in WeatherAutomationRule.allCases where settings.isEnabled(rule) {
            guard shouldTrigger(rule, with: conditions) else { continue }

            let content = UNMutableNotificationContent()
            content.title = "\(rule.title) • \(pool.name)"
            content.body = bodyCopy(for: rule, conditions: conditions)
            content.sound = .default
            content.threadIdentifier = "weather.automation.\(pool.id.uuidString)"
            content.userInfo = [
                "poolId": pool.id.uuidString,
                "automationRule": rule.rawValue
            ]

            let trigger = UNTimeIntervalNotificationTrigger(
                timeInterval: max(60, rule.leadTimeSeconds),
                repeats: false
            )

            requests.append(
                UNNotificationRequest(
                    identifier: notificationIdentifier(poolID: pool.id, rule: rule),
                    content: content,
                    trigger: trigger
                )
            )
        }

        return requests
    }

    private func shouldTrigger(_ rule: WeatherAutomationRule, with conditions: WeatherConditions) -> Bool {
        switch rule {
        case .rainPrep:
            return conditions.condition.isRainy || conditions.humidity >= 80
        case .stormHold:
            switch conditions.condition {
            case .thunderstorm, .heavyRain:
                return true
            default:
                return false
            }
        case .uvWatch:
            return conditions.uvIndex >= 7 || conditions.tempF >= 90
        }
    }

    private func bodyCopy(for rule: WeatherAutomationRule, conditions: WeatherConditions) -> String {
        switch rule {
        case .rainPrep:
            return "Rain risk is rising. Brush/skim debris and run a quick FC check before the next dose."
        case .stormHold:
            return "Storm conditions detected. Hold optional chemical additions and retest once weather settles."
        case .uvWatch:
            return "UV \(conditions.uvIndex) and \(Int(conditions.tempF.rounded()))° can burn chlorine quickly. Plan an FC check near sunset."
        }
    }

    private func makeTestRequest(for pool: Pool) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = "Weather Automations Test • \(pool.name)"
        content.body = "Your WeatherKit reminders are active. PoolBright will notify you when risk conditions are detected."
        content.sound = .default
        content.threadIdentifier = "weather.automation.\(pool.id.uuidString)"

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 10, repeats: false)
        return UNNotificationRequest(
            identifier: testNotificationIdentifier(poolID: pool.id),
            content: content,
            trigger: trigger
        )
    }

    private func notificationIdentifier(poolID: UUID, rule: WeatherAutomationRule) -> String {
        "weather.automation.\(poolID.uuidString).\(rule.rawValue)"
    }

    private func testNotificationIdentifier(poolID: UUID) -> String {
        "weather.automation.\(poolID.uuidString).test"
    }

    private func clearScheduledNotifications(for poolID: UUID) {
        let ids = WeatherAutomationRule.allCases.map { notificationIdentifier(poolID: poolID, rule: $0) }
        notificationCenter.removePendingNotificationRequests(withIdentifiers: ids)
        notificationCenter.removeDeliveredNotifications(withIdentifiers: ids)
    }

    private func clearTestNotification(for poolID: UUID) {
        let testID = testNotificationIdentifier(poolID: poolID)
        notificationCenter.removePendingNotificationRequests(withIdentifiers: [testID])
        notificationCenter.removeDeliveredNotifications(withIdentifiers: [testID])
    }

    private func addNotificationRequest(_ request: UNNotificationRequest) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            notificationCenter.add(request) { error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: ())
                }
            }
        }
    }

    @discardableResult
    private func refreshAuthorizationStatus() async -> UNAuthorizationStatus {
        let settings = await notificationSettings()
        authorizationStatus = settings.authorizationStatus
        return authorizationStatus
    }

    private func ensureNotificationAuthorization() async -> Bool {
        let status = await refreshAuthorizationStatus()
        if isAuthorized(status) {
            return true
        }

        guard status == .notDetermined else {
            return false
        }

        _ = await requestNotificationAuthorization()
        let latestStatus = await refreshAuthorizationStatus()
        return isAuthorized(latestStatus)
    }

    private func isAuthorized(_ status: UNAuthorizationStatus) -> Bool {
        switch status {
        case .authorized, .provisional, .ephemeral:
            return true
        case .denied, .notDetermined:
            return false
        @unknown default:
            return false
        }
    }

    private func requestNotificationAuthorization() async -> Bool {
        await withCheckedContinuation { continuation in
            notificationCenter.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
                continuation.resume(returning: granted)
            }
        }
    }

    private func notificationSettings() async -> UNNotificationSettings {
        await withCheckedContinuation { continuation in
            notificationCenter.getNotificationSettings { settings in
                continuation.resume(returning: settings)
            }
        }
    }

    private func persistSettings() {
        let serializable = Dictionary(
            uniqueKeysWithValues: settingsByPool.map { ($0.key.uuidString, $0.value) }
        )
        guard let data = try? JSONEncoder().encode(serializable) else { return }
        defaults.set(data, forKey: settingsDefaultsKey)
    }

    private static func loadPersistedSettings(defaults: UserDefaults, key: String) -> [UUID: WeatherAutomationSettings] {
        guard let data = defaults.data(forKey: key),
              let stored = try? JSONDecoder().decode([String: WeatherAutomationSettings].self, from: data) else {
            return [:]
        }

        var restored: [UUID: WeatherAutomationSettings] = [:]
        for (id, settings) in stored {
            guard let poolID = UUID(uuidString: id) else { continue }
            restored[poolID] = settings
        }
        return restored
    }
}
