import Foundation
import WidgetKit

enum WidgetDataManager {

    private static let suiteName = "group.com.poolbright.shared"

    static func update(pool: Pool, reading: Reading? = nil) {
        guard let defaults = UserDefaults(suiteName: suiteName) else { return }

        let userId = pool.userId
        defaults.set(userId, forKey: "activeUserId")
        defaults.set(pool.name, forKey: "\(userId).widgetPoolName")

        let latestReading = reading ?? pool.latestReading
        if let r = latestReading {
            if let output = r.dosageOutput {
                defaults.set(output.status.rawValue, forKey: "\(userId).widgetPoolStatus")
            }
            if let fc = r.fc {
                defaults.set(fc, forKey: "\(userId).widgetLastFC")
            }
            if let ph = r.ph {
                defaults.set(ph, forKey: "\(userId).widgetLastPH")
            }
            defaults.set(r.createdAt.timeIntervalSince1970, forKey: "\(userId).widgetLastTestedDate")
        }

        WidgetCenter.shared.reloadAllTimelines()
    }

    static func clear() {
        guard let defaults = UserDefaults(suiteName: suiteName) else { return }
        defaults.removeObject(forKey: "activeUserId")
        // Remove all widget keys — the widget will show defaults
        for key in defaults.dictionaryRepresentation().keys where key.contains("widget") {
            defaults.removeObject(forKey: key)
        }
        WidgetCenter.shared.reloadAllTimelines()
    }
}
