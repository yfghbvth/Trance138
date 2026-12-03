import SwiftUI

struct SettingsView: View {
  @Environment(LocalizationService.self) private var loc
  @Environment(AudioConductor.self) private var conductor
  @State private var vm: SettingsViewModel

  @MainActor
  init(prefs: PreferencesService, db: DatabaseService, loc: LocalizationService) {
    _vm = State(initialValue: SettingsViewModel(prefs: prefs, db: db, loc: loc))
  }

  var body: some View {
    @Bindable var vm = vm
    NavigationStack {
      Form {
        Section(loc.t("settings.theme")) {
          Picker(loc.t("settings.theme"), selection: $vm.themeMode) {
            ForEach(ThemeMode.allCases) { Text(loc.t($0.key)).tag($0) }
          }
          .pickerStyle(.segmented)
          Toggle(loc.t("settings.schedule"), isOn: $vm.scheduleEnabled)
          if vm.scheduleEnabled {
            DatePicker(loc.t("settings.lightAt"), selection: minutesBinding($vm.lightMinutes),
                       displayedComponents: .hourAndMinute)
            DatePicker(loc.t("settings.darkAt"), selection: minutesBinding($vm.darkMinutes),
                       displayedComponents: .hourAndMinute)
          }
        }
        Section(loc.t("settings.language")) {
          Picker(loc.t("settings.language"), selection: $vm.language) {
            ForEach(AppLanguage.allCases) { Text(loc.t($0.key)).tag($0) }
          }
        }
        Section(loc.t("settings.sound")) {
          Toggle(loc.t("settings.sound"), isOn: $vm.soundOn)
          if vm.soundOn {
            HStack {
              Text(loc.t("settings.volume"))
              Slider(value: $vm.volume, in: 0...1)
            }
          }
        }
        Section {
            HStack {
              Text(loc.t("settings.latency"))
              Spacer()
              Text("\(conductor.outputLatencyMs) ms")
                .font(.system(.body, design: .monospaced)).foregroundStyle(.secondary)
            }
            Slider(value: Binding(get: { Double(vm.offsetMs) }, set: { vm.offsetMs = Int($0) }),
                   in: -300...300, step: 5)
          Text(loc.t("settings.offsetHint")).font(.caption2).foregroundStyle(.secondary)
          Picker(loc.t("settings.speed"), selection: $vm.speed) {
            ForEach(NoteSpeed.allCases) { Text(loc.t($0.key)).tag($0) }
          }
        } header: { Text(loc.t("settings.game")) }
        Section(loc.t("settings.data")) {
          Button(role: .destructive) { vm.confirmClearRecords = true } label: {
            Text(loc.t("settings.clearRecords"))
          }
          Button(role: .destructive) { vm.confirmClearDraft = true } label: {
            Text(loc.t("settings.clearDraft"))
          }
        }
        Section {
          Text(loc.t("about.text")).font(.caption).foregroundStyle(.secondary)
        }
      }
      .navigationTitle(loc.t("tab.settings"))
      .confirmationDialog(loc.t("settings.confirmClearRecords"), isPresented: $vm.confirmClearRecords,
                          titleVisibility: .visible) {
        Button(loc.t("action.delete"), role: .destructive) { vm.clearRecords() }
        Button(loc.t("action.cancel"), role: .cancel) {}
      }
      .confirmationDialog(loc.t("settings.confirmClearDraft"), isPresented: $vm.confirmClearDraft,
                          titleVisibility: .visible) {
        Button(loc.t("action.delete"), role: .destructive) { vm.clearDraft() }
        Button(loc.t("action.cancel"), role: .cancel) {}
      }
    }
  }

  private func minutesBinding(_ b: Binding<Int>) -> Binding<Date> {
    Binding {
      Calendar.current.date(bySettingHour: b.wrappedValue / 60, minute: b.wrappedValue % 60,
                            second: 0, of: Date()) ?? Date()
    } set: { d in
      let c = Calendar.current.dateComponents([.hour, .minute], from: d)
      b.wrappedValue = (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }
  }
}
