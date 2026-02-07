import Foundation
import WidgetKit

struct WidgetSharedStore {
    static let appGroupID = "group.com.Diego.DeskHome"
    static let widgetKind = "HomeWidget"

    private enum Keys {
        static let temperatureCelsius = "homekit.temperature.celsius"
        static let humidityPercent = "homekit.humidity.percent"
        static let updatedAt = "homekit.updatedAt"
    }

    static func load() -> (temperatureCelsius: Double?, humidityPercent: Double?, updatedAt: Date?) {
        guard let defaults = UserDefaults(suiteName: appGroupID) else {
            return (nil, nil, nil)
        }

        let temperature = defaults.object(forKey: Keys.temperatureCelsius) as? Double
        let humidity = defaults.object(forKey: Keys.humidityPercent) as? Double
        let updatedAt = defaults.object(forKey: Keys.updatedAt) as? Date

        return (temperature, humidity, updatedAt)
    }

    static func save(temperatureCelsius: Double?, humidityPercent: Double?, updatedAt: Date?) {
        guard let defaults = UserDefaults(suiteName: appGroupID) else {
            return
        }

        if let temperatureCelsius {
            defaults.set(temperatureCelsius, forKey: Keys.temperatureCelsius)
        }

        if let humidityPercent {
            defaults.set(humidityPercent, forKey: Keys.humidityPercent)
        }

        if let updatedAt {
            defaults.set(updatedAt, forKey: Keys.updatedAt)
        }

        WidgetCenter.shared.reloadTimelines(ofKind: widgetKind)
    }
}
