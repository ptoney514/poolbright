import Foundation
import OSLog
import UIKit

enum AnalyticsEvent: String {
    case appLaunch = "app_launch"
    case appRecoveredFromUncleanExit = "app_previous_run_unclean_exit"
    case onboardingStarted = "onboarding_started"
    case onboardingStepCompleted = "onboarding_step_completed"
    case onboardingCompleted = "onboarding_completed"
    case authAttempt = "auth_attempt"
    case authSuccess = "auth_success"
    case authFailed = "auth_failed"
    case guestContinue = "auth_guest_continue"
    case authSignOut = "auth_sign_out"
    case poolCreated = "pool_created"
    case poolUpdated = "pool_updated"
    case poolDeleted = "pool_deleted"
    case readingLogged = "reading_logged"
    case syncMutationFailed = "sync_mutation_failed"
    case syncMutationDeadLettered = "sync_mutation_dead_lettered"
    case clientError = "client_error"
}

enum ObservabilityLevel: String {
    case info
    case warning
    case error
}

final class ObservabilityService {
    static let shared = ObservabilityService()

    private let logger = Logger(subsystem: "com.poolbright.app", category: "observability")
    private let queue = DispatchQueue(label: "com.poolbright.observability", qos: .utility)
    private let session = URLSession(configuration: .ephemeral)
    private let notificationCenter = NotificationCenter.default
    private let sessionId = UUID().uuidString

    private var observerTokens: [NSObjectProtocol] = []
    private var started = false
    private var userId: String?
    private var isGuest = true

    private lazy var config = loadConfiguration()
    private lazy var distinctId = loadDistinctId()
    private lazy var appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
    private lazy var buildNumber = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "0"
    private lazy var sessionMarkerURL: URL? = {
        guard let directory = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first else {
            return nil
        }
        return directory.appendingPathComponent("poolbright-observability-session.lock")
    }()

    private init() {}

    func start() {
        queue.async { [weak self] in
            self?.startLocked()
        }
    }

    func setUserContext(userId: String?, isGuest: Bool) {
        queue.async { [weak self] in
            self?.userId = userId
            self?.isGuest = isGuest
        }
    }

    func track(_ event: AnalyticsEvent, properties: [String: String] = [:]) {
        track(event.rawValue, properties: properties)
    }

    func track(_ eventName: String, properties: [String: String] = [:]) {
        queue.async { [weak self] in
            self?.trackLocked(eventName: eventName, properties: properties)
        }
    }

    func capture(
        error: Error,
        level: ObservabilityLevel = .error,
        context: [String: String] = [:]
    ) {
        capture(
            message: error.localizedDescription,
            level: level,
            context: context,
            errorType: String(reflecting: type(of: error))
        )
    }

    func capture(
        message: String,
        level: ObservabilityLevel = .error,
        context: [String: String] = [:],
        errorType: String = "Error"
    ) {
        queue.async { [weak self] in
            guard let self else { return }
            self.startLocked()

            var properties = context
            properties["level"] = level.rawValue
            properties["message"] = message
            properties["error_type"] = errorType
            self.trackLocked(eventName: AnalyticsEvent.clientError.rawValue, properties: properties)

            self.logLocally(level: level, message: message, properties: properties)
            self.sendSentryEvent(
                message: message,
                level: level,
                errorType: errorType,
                context: properties
            )
        }
    }

    private func startLocked() {
        guard !started else { return }
        started = true

        let hadUncleanExit = consumePreviousSessionMarker()
        writeSessionMarker()
        installLifecycleObservers()

        trackLocked(
            eventName: AnalyticsEvent.appLaunch.rawValue,
            properties: ["app_env": config.environment]
        )

        if hadUncleanExit {
            trackLocked(
                eventName: AnalyticsEvent.appRecoveredFromUncleanExit.rawValue,
                properties: ["app_env": config.environment]
            )
            sendSentryEvent(
                message: "Detected unclean termination from previous app session.",
                level: .warning,
                errorType: "UncleanTermination",
                context: [:]
            )
        }
    }

    private func installLifecycleObservers() {
        guard observerTokens.isEmpty else { return }

        let terminateToken = notificationCenter.addObserver(
            forName: UIApplication.willTerminateNotification,
            object: nil,
            queue: nil
        ) { [weak self] _ in
            self?.queue.async { [weak self] in
                self?.clearSessionMarker()
            }
        }

        let backgroundToken = notificationCenter.addObserver(
            forName: UIApplication.didEnterBackgroundNotification,
            object: nil,
            queue: nil
        ) { [weak self] _ in
            self?.queue.async { [weak self] in
                self?.touchSessionMarker()
            }
        }

        observerTokens = [terminateToken, backgroundToken]
    }

    private func trackLocked(eventName: String, properties: [String: String]) {
        startLocked()

        let mergedProperties = mergeBaseProperties(with: properties)
        logLocally(level: .info, message: "Tracked event: \(eventName)", properties: mergedProperties)

        guard config.enabled,
              let apiKey = config.posthogApiKey,
              let endpoint = config.posthogCaptureURL else {
            return
        }

        var payload: [String: Any] = [
            "api_key": apiKey,
            "event": eventName,
            "distinct_id": distinctId,
            "properties": mergedProperties
        ]

        if !config.environment.isEmpty {
            payload["sent_at"] = ISO8601DateFormatter().string(from: Date())
        }

        sendJSON(payload, to: endpoint)
    }

    private func mergeBaseProperties(with properties: [String: String]) -> [String: String] {
        var merged = properties
        merged["session_id"] = sessionId
        merged["app_version"] = appVersion
        merged["build_number"] = buildNumber
        merged["app_env"] = config.environment
        merged["is_guest"] = isGuest ? "true" : "false"
        if let userId, !userId.isEmpty {
            merged["user_id"] = userId
        }
        return merged
    }

    private func logLocally(level: ObservabilityLevel, message: String, properties: [String: String]) {
        let details = properties
            .map { "\($0.key)=\($0.value)" }
            .sorted()
            .joined(separator: " ")

        switch level {
        case .info:
            logger.info("\(message, privacy: .public) \(details, privacy: .public)")
        case .warning:
            logger.warning("\(message, privacy: .public) \(details, privacy: .public)")
        case .error:
            logger.error("\(message, privacy: .public) \(details, privacy: .public)")
        }
    }

    private func sendSentryEvent(
        message: String,
        level: ObservabilityLevel,
        errorType: String,
        context: [String: String]
    ) {
        guard config.enabled, let sentryStoreURL = config.sentryStoreURL else { return }

        var tags: [String: String] = [
            "app_env": config.environment,
            "app_version": appVersion,
            "build_number": buildNumber
        ]
        if let userId, !userId.isEmpty {
            tags["user_id"] = userId
        }

        let eventId = UUID().uuidString.replacingOccurrences(of: "-", with: "")
        let payload: [String: Any] = [
            "event_id": eventId,
            "platform": "cocoa",
            "level": level.rawValue,
            "logger": "poolbright-ios",
            "timestamp": ISO8601DateFormatter().string(from: Date()),
            "environment": config.environment,
            "release": "poolbright@\(appVersion)+\(buildNumber)",
            "message": message,
            "tags": tags,
            "extra": context,
            "exception": [
                "values": [
                    [
                        "type": errorType,
                        "value": message
                    ]
                ]
            ]
        ]

        sendJSON(payload, to: sentryStoreURL)
    }

    private func sendJSON(_ payload: [String: Any], to url: URL) {
        guard JSONSerialization.isValidJSONObject(payload) else {
            logger.warning("Observability payload was not JSON serializable.")
            return
        }

        do {
            let data = try JSONSerialization.data(withJSONObject: payload)
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = data
            request.timeoutInterval = 5

            session.dataTask(with: request) { [weak self] _, response, error in
                guard let self else { return }
                if let error {
                    self.logger.warning("Observability send failed: \(error.localizedDescription, privacy: .public)")
                    return
                }
                if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
                    self.logger.warning("Observability send returned status \(http.statusCode, privacy: .public)")
                }
            }.resume()
        } catch {
            logger.warning("Observability payload encode failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func consumePreviousSessionMarker() -> Bool {
        guard let markerURL = sessionMarkerURL else { return false }
        let exists = FileManager.default.fileExists(atPath: markerURL.path)
        if exists {
            try? FileManager.default.removeItem(at: markerURL)
        }
        return exists
    }

    private func writeSessionMarker() {
        guard let markerURL = sessionMarkerURL else { return }
        let marker = "started_at=\(Date().timeIntervalSince1970)\nsession_id=\(sessionId)"
        try? marker.data(using: .utf8)?.write(to: markerURL, options: [.atomic])
    }

    private func touchSessionMarker() {
        guard let markerURL = sessionMarkerURL else { return }
        guard FileManager.default.fileExists(atPath: markerURL.path) else {
            writeSessionMarker()
            return
        }
        writeSessionMarker()
    }

    private func clearSessionMarker() {
        guard let markerURL = sessionMarkerURL else { return }
        try? FileManager.default.removeItem(at: markerURL)
    }

    private func loadDistinctId() -> String {
        let defaults = UserDefaults.standard
        let key = "observability.distinct_id"
        if let existing = defaults.string(forKey: key), !existing.isEmpty {
            return existing
        }
        let created = UUID().uuidString
        defaults.set(created, forKey: key)
        return created
    }

    private func loadConfiguration() -> Configuration {
        let processEnv = ProcessInfo.processInfo.environment
        let bundleDict = Bundle.main.infoDictionary ?? [:]

        func read(_ key: String) -> String? {
            if let envValue = processEnv[key], !envValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return envValue
            }
            if let bundleValue = bundleDict[key] as? String,
               !bundleValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return bundleValue
            }
            return nil
        }

        let enabledString = read("OBS_ENABLED")?.lowercased()
        let enabled = enabledString != "false" && enabledString != "0"

        let environment = read("OBS_ENVIRONMENT") ?? (processEnv["DEBUG"] == "1" ? "debug" : "production")
        let posthogKey = read("OBS_POSTHOG_API_KEY")
        let posthogHost = read("OBS_POSTHOG_HOST") ?? "https://us.i.posthog.com"
        let sentryDSN = read("OBS_SENTRY_DSN")

        return Configuration(
            enabled: enabled,
            environment: environment,
            posthogApiKey: posthogKey,
            posthogCaptureURL: posthogCaptureURL(from: posthogHost),
            sentryStoreURL: sentryStoreURL(from: sentryDSN)
        )
    }

    private func posthogCaptureURL(from host: String) -> URL? {
        guard var components = URLComponents(string: host) else { return nil }
        let trimmedPath = components.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        if trimmedPath.isEmpty {
            components.path = "/capture/"
        } else {
            components.path = "/\(trimmedPath)/capture/"
        }
        return components.url
    }

    private func sentryStoreURL(from dsn: String?) -> URL? {
        guard let dsn, !dsn.isEmpty else { return nil }
        guard let components = URLComponents(string: dsn),
              let scheme = components.scheme,
              let host = components.host,
              let publicKey = components.user else {
            return nil
        }

        let projectId = components.path.split(separator: "/").last.map(String.init)
        guard let projectId, !projectId.isEmpty else { return nil }

        var storeComponents = URLComponents()
        storeComponents.scheme = scheme
        storeComponents.host = host
        storeComponents.path = "/api/\(projectId)/store/"
        storeComponents.queryItems = [
            URLQueryItem(name: "sentry_key", value: publicKey),
            URLQueryItem(name: "sentry_version", value: "7"),
            URLQueryItem(name: "sentry_client", value: "poolbright-ios-observability/1.0")
        ]
        return storeComponents.url
    }
}

private extension ObservabilityService {
    struct Configuration {
        let enabled: Bool
        let environment: String
        let posthogApiKey: String?
        let posthogCaptureURL: URL?
        let sentryStoreURL: URL?
    }
}
