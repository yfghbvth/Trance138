import SwiftUI

@main
@MainActor
struct Trance138App: App {
  @State private var db: DatabaseService
  @State private var prefs: PreferencesService
  @State private var loc: LocalizationService
  @State private var theme: ThemeService
  @State private var conductor = AudioConductor()
  @State private var router = Router()
  @State private var session = SessionStore()
  @Environment(\.scenePhase) private var scenePhase

  init() {
    let d = try! DatabaseService()
    let p = PreferencesService()
    _db = State(initialValue: d)
    _prefs = State(initialValue: p)
    _loc = State(initialValue: LocalizationService(language: p.language))
    _theme = State(initialValue: ThemeService(prefs: p))
  }

  var body: some Scene {
    WindowGroup {
      RootTabView()
        .environment(db).environment(prefs).environment(loc)
        .environment(theme).environment(conductor)
        .environment(router).environment(session)
        .preferredColorScheme(theme.effectiveScheme)
        .tint(Color(red: 0, green: 0.85, blue: 1))
        .onChange(of: scenePhase) { _, p in if p == .active { theme.refresh() } }
    }
  }
}
