import SwiftUI

/// Player settings, stored in UserDefaults.
@MainActor
@Observable
final class SettingsStore {
    var soundOn: Bool { didSet { defaults.set(soundOn, forKey: Keys.sound) } }
    var hapticsOn: Bool { didSet { defaults.set(hapticsOn, forKey: Keys.haptics) } }
    var reduceMotion: Bool { didSet { defaults.set(reduceMotion, forKey: Keys.reduceMotion) } }

    private let defaults: UserDefaults

    private enum Keys {
        static let sound = "settings.sound"
        static let haptics = "settings.haptics"
        static let reduceMotion = "settings.reduceMotion"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [Keys.sound: true, Keys.haptics: true, Keys.reduceMotion: false])
        soundOn = defaults.bool(forKey: Keys.sound)
        hapticsOn = defaults.bool(forKey: Keys.haptics)
        reduceMotion = defaults.bool(forKey: Keys.reduceMotion)
    }
}
