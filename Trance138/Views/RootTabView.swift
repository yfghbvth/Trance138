import SwiftUI

struct RootTabView: View {
  @Environment(Router.self) private var router
  @Environment(LocalizationService.self) private var loc
  @Environment(PreferencesService.self) private var prefs
  @Environment(DatabaseService.self) private var db

  var body: some View {
    @Bindable var router = router
    TabView(selection: $router.tab) {
      LevelSelectView()
        .tabItem { Label(loc.t("tab.play"), systemImage: "waveform") }
        .tag(Router.Tab.play)
      RecordsView()
        .tabItem { Label(loc.t("tab.records"), systemImage: "trophy") }
        .tag(Router.Tab.records)
      SettingsView(prefs: prefs, db: db, loc: loc)
        .tabItem { Label(loc.t("tab.settings"), systemImage: "gearshape") }
        .tag(Router.Tab.settings)
    }
  }
}
