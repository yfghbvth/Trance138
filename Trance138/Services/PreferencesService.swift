import Foundation
import Observation

@MainActor
@Observable
final class PreferencesService {
  var themeMode: ThemeMode { didSet { d.set(themeMode.rawValue, forKey: "themeMode") } }
  var language: AppLanguage { didSet { d.set(language.rawValue, forKey: "language") } }
  var soundOn: Bool { didSet { d.set(soundOn, forKey: "soundOn") } }
  var volume: Double { didSet { d.set(volume, forKey: "volume") } }
  var scheduleEnabled: Bool { didSet { d.set(scheduleEnabled, forKey: "scheduleEnabled") } }
  var lightMinutes: Int { didSet { d.set(lightMinutes, forKey: "lightMinutes") } }
  var darkMinutes: Int { didSet { d.set(darkMinutes, forKey: "darkMinutes") } }

  private let d = UserDefaults.standard

  init() {
    d.register(defaults: ["themeMode": "system", "language": "system", "soundOn": true,
                          "volume": 0.8, "scheduleEnabled": false, "lightMinutes": 420, "darkMinutes": 1260])
    themeMode = ThemeMode(rawValue: d.string(forKey: "themeMode") ?? "") ?? .system
    language = AppLanguage(rawValue: d.string(forKey: "language") ?? "") ?? .system
    soundOn = d.bool(forKey: "soundOn")
    volume = d.double(forKey: "volume")
    scheduleEnabled = d.bool(forKey: "scheduleEnabled")
    lightMinutes = d.integer(forKey: "lightMinutes")
    darkMinutes = d.integer(forKey: "darkMinutes")
  }
}
