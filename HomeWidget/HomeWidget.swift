import WidgetKit
import SwiftUI

private enum HomeWidgetSharedStore {
    static let appGroupID = "group.com.Diego.DeskHome"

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
}

struct HomeClimateEntry: TimelineEntry {
    let date: Date
    let temperatureCelsius: Double?
    let humidityPercent: Double?
    let updatedAt: Date?

    var hasValues: Bool {
        temperatureCelsius != nil || humidityPercent != nil
    }
}

struct HomeClimateProvider: TimelineProvider {
    func placeholder(in context: Context) -> HomeClimateEntry {
        HomeClimateEntry(
            date: .now,
            temperatureCelsius: 24.5,
            humidityPercent: 56,
            updatedAt: .now
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (HomeClimateEntry) -> Void) {
        let data = HomeWidgetSharedStore.load()
        completion(
            HomeClimateEntry(
                date: .now,
                temperatureCelsius: data.temperatureCelsius,
                humidityPercent: data.humidityPercent,
                updatedAt: data.updatedAt
            )
        )
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<HomeClimateEntry>) -> Void) {
        let data = HomeWidgetSharedStore.load()
        let entry = HomeClimateEntry(
            date: .now,
            temperatureCelsius: data.temperatureCelsius,
            humidityPercent: data.humidityPercent,
            updatedAt: data.updatedAt
        )
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 15, to: .now) ?? .now
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }
}

struct HomeWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family

    let entry: HomeClimateEntry

    var body: some View {
        Group {
            switch family {
            case .systemMedium:
                mediumLayout
            default:
                smallLayout
            }
        }
        .widgetURL(URL(string: "deskhome://homekit"))
    }

    private var smallLayout: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("家居环境", systemImage: "house.fill")
                .font(.headline)

            Spacer(minLength: 0)

            metricRow(title: "温度", symbol: "thermometer", value: temperatureText)
            metricRow(title: "湿度", symbol: "humidity", value: humidityText)

            Spacer(minLength: 0)

            Text(updateText)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(12)
    }

    private var mediumLayout: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                Label("家庭 HomeKit", systemImage: "house.fill")
                    .font(.headline)

                metricRow(title: "温度", symbol: "thermometer.medium", value: temperatureText)
                metricRow(title: "湿度", symbol: "humidity.fill", value: humidityText)

                Text(updateText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)

            if entry.hasValues {
                Gauge(value: normalizedHumidity, in: 0...100) {
                    Text("舒适度")
                } currentValueLabel: {
                    Text("\(Int(normalizedHumidity))%")
                }
                .gaugeStyle(.accessoryCircular)
                .tint(.blue)
                .frame(width: 80, height: 80)
            } else {
                VStack(alignment: .center, spacing: 6) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.title3)
                        .foregroundStyle(.orange)
                    Text("暂无数据")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(width: 80, height: 80)
            }
        }
        .padding(14)
    }

    private func metricRow(title: String, symbol: String, value: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: symbol)
                .foregroundStyle(.secondary)
            Text(title)
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
            Text(value)
                .fontWeight(.semibold)
        }
        .font(.subheadline)
    }

    private var temperatureText: String {
        guard let temperatureCelsius = entry.temperatureCelsius else {
            return "--"
        }

        let measurement = Measurement(value: temperatureCelsius, unit: UnitTemperature.celsius)
        return measurement.formatted(.measurement(width: .abbreviated))
    }

    private var humidityText: String {
        guard let humidityPercent = entry.humidityPercent else {
            return "--"
        }

        let percent = humidityPercent.formatted(.number.precision(.fractionLength(0)))
        return "\(percent)%"
    }

    private var updateText: String {
        guard let updatedAt = entry.updatedAt else {
            return "打开 App 后会同步 HomeKit"
        }

        return "更新于 \(updatedAt.formatted(date: .omitted, time: .shortened))"
    }

    private var normalizedHumidity: Double {
        min(max(entry.humidityPercent ?? 0, 0), 100)
    }
}

struct HomeWidget: Widget {
    let kind: String = "HomeWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: HomeClimateProvider()) { entry in
            HomeWidgetEntryView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("家庭温湿度")
        .description("显示 HomeKit 当前温度与湿度")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

#Preview(as: .systemSmall) {
    HomeWidget()
} timeline: {
    HomeClimateEntry(date: .now, temperatureCelsius: 24.5, humidityPercent: 58, updatedAt: .now)
    HomeClimateEntry(date: .now, temperatureCelsius: nil, humidityPercent: nil, updatedAt: nil)
}
