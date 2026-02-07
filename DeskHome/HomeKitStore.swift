import Foundation
import Combine

#if canImport(HomeKit)
import HomeKit
#endif

@MainActor
final class HomeKitStore: NSObject, ObservableObject {
    @Published private(set) var temperatureCelsius: Double?
    @Published private(set) var humidityPercent: Double?
    @Published private(set) var lastUpdated: Date?
    @Published private(set) var statusMessage: String = "Loading HomeKit…"

#if canImport(HomeKit)
    private let homeManager: HMHomeManager
#endif

    override init() {
#if canImport(HomeKit)
        self.homeManager = HMHomeManager()
#endif
        super.init()

        let cached = WidgetSharedStore.load()
        self.temperatureCelsius = cached.temperatureCelsius
        self.humidityPercent = cached.humidityPercent
        self.lastUpdated = cached.updatedAt

#if canImport(HomeKit)
        homeManager.delegate = self
#else
        statusMessage = "当前平台不支持 HomeKit"
#endif
    }

#if canImport(HomeKit)
    private func connectToAccessories() {
        guard homeManager.authorizationStatus == .authorized else {
            statusMessage = "需要授权 HomeKit 权限"
            return
        }

        guard let home = homeManager.primaryHome ?? homeManager.homes.first else {
            statusMessage = "未找到 Home"
            return
        }

        statusMessage = "正在监听 \(home.name)"

        for accessory in home.accessories {
            accessory.delegate = self
            configureAccessory(accessory)
        }
    }

    private func configureAccessory(_ accessory: HMAccessory) {
        for service in accessory.services {
            for characteristic in service.characteristics {
                if characteristic.characteristicType == HMCharacteristicTypeCurrentTemperature
                    || characteristic.characteristicType == HMCharacteristicTypeCurrentRelativeHumidity {
                    configureCharacteristic(characteristic)
                }
            }
        }
    }

    private func configureCharacteristic(_ characteristic: HMCharacteristic) {
        characteristic.enableNotification(true) { _ in }
        characteristic.readValue { _ in }
    }

    private func handleCharacteristicUpdate(_ characteristic: HMCharacteristic) {
        if characteristic.characteristicType == HMCharacteristicTypeCurrentTemperature,
           let value = characteristic.value as? NSNumber {
            temperatureCelsius = value.doubleValue
        }

        if characteristic.characteristicType == HMCharacteristicTypeCurrentRelativeHumidity,
           let value = characteristic.value as? NSNumber {
            humidityPercent = value.doubleValue
        }

        lastUpdated = Date()
        WidgetSharedStore.save(
            temperatureCelsius: temperatureCelsius,
            humidityPercent: humidityPercent,
            updatedAt: lastUpdated
        )
    }
#endif
}

#if canImport(HomeKit)
extension HomeKitStore: HMHomeManagerDelegate {
    func homeManagerDidUpdateHomes(_ manager: HMHomeManager) {
        connectToAccessories()
    }

    func homeManager(_ manager: HMHomeManager, didUpdate status: HMHomeManagerAuthorizationStatus) {
        connectToAccessories()
    }
}

extension HomeKitStore: HMAccessoryDelegate {
    func accessoryDidUpdateServices(_ accessory: HMAccessory) {
        configureAccessory(accessory)
    }

    func accessory(_ accessory: HMAccessory, service: HMService, didUpdateValueFor characteristic: HMCharacteristic) {
        handleCharacteristicUpdate(characteristic)
    }
}
#endif
