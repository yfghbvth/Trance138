import SwiftUI
import Observation

@MainActor
@Observable
final class ThemeService {
  private let prefs: PreferencesService
  private var tick = 0

    init(prefs: PreferencesService) {
      self.prefs = prefs
      Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
        guard let self else { return }
        Task { @MainActor in self.tick += 1 }
      }
    }

  func refresh() { tick += 1 }

  var effectiveScheme: ColorScheme? {
    _ = tick
    switch prefs.themeMode {
    case .light: return .light
    case .dark: return .dark
    case .system:
      guard prefs.scheduleEnabled, prefs.lightMinutes != prefs.darkMinutes else { return nil }
      return isDarkNow ? .dark : .light
    }
  }

  private var isDarkNow: Bool {
    let c = Calendar.current.dateComponents([.hour, .minute], from: Date())
    let m = (c.hour ?? 0) * 60 + (c.minute ?? 0)
    let l = prefs.lightMinutes, d = prefs.darkMinutes
    return l < d ? (m >= d || m < l) : (m >= d && m < l)
  }
}
