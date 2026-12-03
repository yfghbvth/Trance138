import SwiftUI

struct RecordsView: View {
  @Environment(DatabaseService.self) private var db
  @Environment(LocalizationService.self) private var loc
  @Environment(\.colorScheme) private var scheme
  @State private var vm = RecordsViewModel()

  var body: some View {
    @Bindable var vm = vm
    NavigationStack {
      ZStack {
        NeonBackground()
        VStack(spacing: 0) {
          Picker("", selection: $vm.filter) {
            Text(loc.t("records.all")).tag(String?.none)
            ForEach(LevelCatalog.all) { l in
              Text(loc.t(l.nameKey)).tag(String?.some(l.id))
            }
          }
          .pickerStyle(.segmented)
          .padding(12)
          if vm.entries.isEmpty {
            Spacer()
            ContentUnavailableView(loc.t("records.empty"), systemImage: "waveform")
            Spacer()
          } else {
            List(vm.entries, id: \.id) { r in
              HStack(spacing: 12) {
                GradeBadge(grade: r.grade)
                VStack(alignment: .leading, spacing: 3) {
                  Text(r.score.formatted(.number.locale(loc.locale)))
                    .font(.system(.title3, design: .monospaced).weight(.bold))
                  Text(loc.t(LevelCatalog[r.levelId]?.nameKey ?? r.levelId))
                    .font(.caption).foregroundStyle(.secondary)
                  Text(r.date.formatted(.dateTime.year().month(.abbreviated).day().hour().minute().locale(loc.locale)))
                    .font(.system(.caption2, design: .monospaced)).foregroundStyle(.secondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 3) {
                  Text("×\(r.maxCombo)").font(.system(.subheadline, design: .monospaced))
                  Text(r.accuracy.formatted(.number.precision(.fractionLength(1)).locale(loc.locale)) + "%")
                    .font(.caption).foregroundStyle(.secondary)
                }
              }
              .listRowBackground(Color.clear)
            }
            .scrollContentBackground(.hidden)
          }
        }
      }
      .navigationTitle(loc.t("records.title"))
    }
    .onAppear { vm.configure(db: db); vm.reload() }
  }
}
