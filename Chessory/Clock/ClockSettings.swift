import Foundation
import Observation

@Observable
final class ClockSettings {
    var isAutomatic: Bool {
        didSet {
            UserDefaults.standard.set(isAutomatic, forKey: SettingsKey.automaticClock)
        }
    }
    var switchDelayMilliseconds: Int {
        didSet {
            UserDefaults.standard.set(switchDelayMilliseconds, forKey: SettingsKey.automaticClockDelay)
        }
    }

    init() {
        isAutomatic = UserDefaults.standard.bool(forKey: SettingsKey.automaticClock)
        switchDelayMilliseconds = UserDefaults.standard.object(forKey: SettingsKey.automaticClockDelay) as? Int ?? 150
    }
}
