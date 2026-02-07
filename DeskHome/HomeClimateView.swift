import SwiftUI

struct HomeClimateView: View {
    @ObservedObject var store: HomeKitStore

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("HomeKit")
                .font(.title2)
                .bold()

            if let temperature = store.temperatureCelsius {
                let measurement = Measurement(value: temperature, unit: UnitTemperature.celsius)
                Text("温度: \(measurement.formatted(.measurement(width: .abbreviated)))")
            } else {
                Text("温度: --")
                    .foregroundStyle(.secondary)
            }

            if let humidity = store.humidityPercent {
                Text("湿度: \(humidity, format: .number.precision(.fractionLength(0)))%")
            } else {
                Text("湿度: --")
                    .foregroundStyle(.secondary)
            }

            if let updated = store.lastUpdated {
                Text("更新: \(updated.formatted(date: .abbreviated, time: .standard))")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Text(store.statusMessage)
                .font(.footnote)
                .foregroundStyle(.secondary)

            Spacer()
        }
        .padding()
    }
}

#Preview {
    HomeClimateView(store: HomeKitStore())
}
