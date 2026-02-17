import Foundation
import WidgetKit

enum WidgetDataManager {

    private static let suiteName = "group.com.poolbright.shared"

    static func update(pool: Pool, reading: Reading? = nil) {
        guard let defaults = UserDefaults(suiteName: suiteName) else { return }

        defaults.set(pool.name, forKey: "widgetPoolName")

        let latestReading = reading ?? pool.latestReading
        if let r = latestReading {
            if let output = r.dosageOutput {
                defaults.set(output.status.rawValue, forKey: "widgetPoolStatus")
            }
            if let fc = r.fc {
                defaults.set(fc, forKey: "widgetLastFC")
            }
            if let ph = r.ph {
                defaults.set(ph, forKey: "widgetLastPH")
            }
            defaults.set(r.createdAt.timeIntervalSince1970, forKey: "widgetLastTestedDate")
        }

        WidgetCenter.shared.reloadAllTimelines()
    }
}
