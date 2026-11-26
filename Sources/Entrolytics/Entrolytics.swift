import Foundation
import UIKit

public class Entrolytics {
    public static let shared = Entrolytics()

    private var config: EntrolyticsConfig?
    private var session = URLSession.shared
    private var offlineQueue: [Event] = []
    private let offlineQueueKey = "com.entrolytics.offlineQueue"
    private var isInitialized = false

    // Identity persistence keys (UserDefaults).
    private let visitorIdKey = "com.entrolytics.visitorId"
    private let sessionIdKey = "com.entrolytics.sessionId"
    private let sessionLastActivityKey = "com.entrolytics.sessionLastActivity"

    /// Idle window after which a new session is started (30 minutes).
    private let sessionIdleTimeout: TimeInterval = 30 * 60

    private init() {
        setupNotifications()
    }

    // MARK: - Configuration

    public struct EntrolyticsConfig {
        let endpoint: String
        let apiKey: String
        let websiteId: String
        let debug: Bool
        let enableOfflineTracking: Bool
        let maxOfflineEvents: Int

        public init(
            endpoint: String,
            apiKey: String,
            websiteId: String,
            debug: Bool = false,
            enableOfflineTracking: Bool = true,
            maxOfflineEvents: Int = 100
        ) {
            self.endpoint = endpoint
            self.apiKey = apiKey
            self.websiteId = websiteId
            self.debug = debug
            self.enableOfflineTracking = enableOfflineTracking
            self.maxOfflineEvents = maxOfflineEvents
        }
    }

    public struct Event {
        let event: String
        let properties: [String: Any]?
        let timestamp: Date?

        public init(event: String, properties: [String: Any]? = nil, timestamp: Date? = nil) {
            self.event = event
            self.properties = properties
            self.timestamp = timestamp
        }
    }

    // MARK: - Public API

    public func initialize(config: EntrolyticsConfig) {
        self.config = config
        self.isInitialized = true

        if config.debug {
            print("[Entrolytics] Initialized with config: \(config)")
        }

        if config.enableOfflineTracking {
            loadOfflineQueue()
            flushOfflineQueue()
        }

        // Track app open
        track(Event(event: "app_open", properties: [
            "platform": "ios",
            "version": UIDevice.current.systemVersion
        ]))
    }

    public func track(_ event: Event) {
        guard isInitialized, let config = config else {
            print("[Entrolytics] Error: Not initialized. Call initialize() first.")
            return
        }

        let timestamp = event.timestamp ?? Date()
        var properties = event.properties ?? [:]
        properties["platform"] = "ios"
        properties["app_state"] = UIApplication.shared.applicationState.description

        let payload: [String: Any] = [
            "websiteId": config.websiteId,
            "eventId": UUID().uuidString,
            "sessionId": currentSessionId(),
            "visitorId": currentVisitorId(),
            "url": "app://ios/\(event.event)",
            "eventType": event.event == "screen_view" ? "pageview" : "custom_event",
            "eventName": event.event,
            "timestamp": ISO8601DateFormatter().string(from: timestamp),
            "properties": properties
        ]

        if config.debug {
            print("[Entrolytics] Tracking event: \(payload)")
        }

        sendEvent(payload: payload)
    }

    public func trackScreen(_ screenName: String, properties: [String: Any]? = nil) {
        var props = properties ?? [:]
        props["screen_name"] = screenName
        track(Event(event: "screen_view", properties: props))
    }

    public func identify(_ userId: String, traits: [String: Any]? = nil) {
        var props = traits ?? [:]
        props["userId"] = userId
        track(Event(event: "identify", properties: props))
    }

    // MARK: - Identity

    /// Returns the persisted visitor ID, generating and storing one on first use.
    /// The visitor ID lives for the app install lifetime.
    private func currentVisitorId() -> String {
        let defaults = UserDefaults.standard

        if let existing = defaults.string(forKey: visitorIdKey) {
            return existing
        }

        let visitorId = UUID().uuidString
        defaults.set(visitorId, forKey: visitorIdKey)
        return visitorId
    }

    /// Returns the current session ID, rolling it over after `sessionIdleTimeout`
    /// of inactivity. The last-activity timestamp is refreshed on every call.
    private func currentSessionId() -> String {
        let defaults = UserDefaults.standard
        let now = Date()

        let lastActivity = defaults.object(forKey: sessionLastActivityKey) as? Date
        let existing = defaults.string(forKey: sessionIdKey)

        let sessionId: String
        if let existing = existing,
           let lastActivity = lastActivity,
           now.timeIntervalSince(lastActivity) < sessionIdleTimeout {
            sessionId = existing
        } else {
            sessionId = UUID().uuidString
            defaults.set(sessionId, forKey: sessionIdKey)
        }

        defaults.set(now, forKey: sessionLastActivityKey)
        return sessionId
    }

    // MARK: - Private Methods

    private func sendEvent(payload: [String: Any]) {
        guard let config = config else { return }
        guard let url = URL(string: "\(config.endpoint)/collect") else { return }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(config.apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue(config.apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue(config.apiKey, forHTTPHeaderField: "x-entrolytics-api-key")

        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: payload)
        } catch {
            if config.debug {
                print("[Entrolytics] Error serializing payload: \(error)")
            }
            return
        }

        let task = session.dataTask(with: request) { [weak self] data, response, error in
            guard let self = self, let config = self.config else { return }

            if let error = error {
                if config.debug {
                    print("[Entrolytics] Tracking error: \(error)")
                }

                if config.enableOfflineTracking {
                    self.queueOfflineEvent(payload)
                }
                return
            }

            if let httpResponse = response as? HTTPURLResponse {
                if config.debug && !(200...299).contains(httpResponse.statusCode) {
                    print("[Entrolytics] Tracking failed with status: \(httpResponse.statusCode)")
                }
            }
        }

        task.resume()
    }

    private func setupNotifications() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appDidEnterBackground),
            name: UIApplication.didEnterBackgroundNotification,
            object: nil
        )

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appWillEnterForeground),
            name: UIApplication.willEnterForegroundNotification,
            object: nil
        )
    }

    @objc private func appDidEnterBackground() {
        track(Event(event: "app_background", properties: ["platform": "ios"]))
    }

    @objc private func appWillEnterForeground() {
        track(Event(event: "app_foreground", properties: ["platform": "ios"]))

        if let config = config, config.enableOfflineTracking {
            flushOfflineQueue()
        }
    }

    // MARK: - Offline Queue

    private func queueOfflineEvent(_ payload: [String: Any]) {
        guard let config = config else { return }

        offlineQueue.append(Event(
            event: payload["event"] as? String ?? "unknown",
            properties: payload["properties"] as? [String: Any],
            timestamp: nil
        ))

        if offlineQueue.count > config.maxOfflineEvents {
            offlineQueue.removeFirst(offlineQueue.count - config.maxOfflineEvents)
        }

        saveOfflineQueue()
    }

    private func loadOfflineQueue() {
        guard let data = UserDefaults.standard.data(forKey: offlineQueueKey) else { return }

        do {
            if let array = try JSONSerialization.jsonObject(with: data) as? [[String: Any]] {
                offlineQueue = array.compactMap { dict in
                    guard let event = dict["event"] as? String else { return nil }
                    return Event(
                        event: event,
                        properties: dict["properties"] as? [String: Any],
                        timestamp: nil
                    )
                }
            }
        } catch {
            if config?.debug == true {
                print("[Entrolytics] Failed to load offline queue: \(error)")
            }
        }
    }

    private func saveOfflineQueue() {
        let array = offlineQueue.map { event -> [String: Any] in
            var dict: [String: Any] = ["event": event.event]
            if let properties = event.properties {
                dict["properties"] = properties
            }
            return dict
        }

        do {
            let data = try JSONSerialization.data(withJSONObject: array)
            UserDefaults.standard.set(data, forKey: offlineQueueKey)
        } catch {
            if config?.debug == true {
                print("[Entrolytics] Failed to save offline queue: \(error)")
            }
        }
    }

    private func flushOfflineQueue() {
        guard !offlineQueue.isEmpty else { return }

        let events = offlineQueue
        offlineQueue.removeAll()
        saveOfflineQueue()

        for event in events {
            track(event)
        }
    }
}

// MARK: - Extensions

extension UIApplication.State {
    var description: String {
        switch self {
        case .active: return "active"
        case .inactive: return "inactive"
        case .background: return "background"
        @unknown default: return "unknown"
        }
    }
}
