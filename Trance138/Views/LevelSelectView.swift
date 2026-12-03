import SwiftUI

struct LevelSelectView: View {
  @Environment(DatabaseService.self) private var db
  @Environment(Router.self) private var router
  @Environment(LocalizationService.self) private var loc
  @Environment(\.colorScheme) private var scheme
  @State private var vm = LevelSelectViewModel()

  var body: some View {
    @Bindable var router = router
    NavigationStack(path: $router.gamePath) {
      ZStack {
        NeonBackground()
        ScrollView {
          VStack(spacing: 14) {
            LocalizedBanner()
            if let d = vm.draft, let l = vm.draftLevel {
              VStack(alignment: .leading, spacing: 8) {
                Label(loc.t("draft.title"), systemImage: "arrow.clockwise.circle")
                  .font(.system(.headline, design: .rounded).weight(.bold))
                Text("\(loc.t(l.nameKey)) • \(Duration.seconds(d.time).formatted(.time(pattern: .minuteSecond)))")
                  .font(.system(.subheadline, design: .monospaced))
                Text("\(loc.t("draft.saved")): \(d.savedAt.formatted(.dateTime.day().month(.abbreviated).hour().minute().locale(loc.locale)))")
                  .font(.caption).foregroundStyle(.secondary)
                Button { router.start(l.id, resume: true) } label: {
                  Text(loc.t("draft.resume")).frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
              }
              .neonCard(scheme)
            }
            ForEach(LevelCatalog.all) { l in
              VStack(alignment: .leading, spacing: 8) {
                HStack {
                  Text(loc.t(l.nameKey))
                    .font(.system(.title3, design: .rounded).weight(.heavy))
                  Spacer()
                  Text(String(repeating: "★", count: l.stars))
                    .foregroundStyle(Neon.lane(0, scheme))
                }
                Text(loc.t(l.descKey)).font(.subheadline).foregroundStyle(.secondary)
                HStack {
                  Text("\(loc.t("select.duration")): \(Duration.seconds(l.duration).formatted(.time(pattern: .minuteSecond)))")
                  Spacer()
                  if let b = vm.bests[l.id] {
                    Text("\(loc.t("select.best")): \(b.formatted(.number.locale(loc.locale)))")
                      .foregroundStyle(Neon.lane(3, scheme))
                  }
                }
                .font(.system(.caption, design: .monospaced))
                Button { router.start(l.id, resume: false) } label: {
                  Label(loc.t("select.play"), systemImage: "play.fill").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
              }
              .neonCard(scheme)
            }
            VStack(alignment: .leading, spacing: 6) {
              Text(loc.t("howto.title")).font(.system(.headline, design: .rounded).weight(.bold))
              Text(loc.t("howto.text")).font(.footnote).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .neonCard(scheme)
          }
          .padding(16)
        }
      }
      .navigationTitle(loc.t("select.title"))
      .navigationDestination(for: GameRoute.self) { route in
        switch route {
        case .play(let id, let resume): GameView(levelId: id, resume: resume)
        case .results(let s): ResultsView(summary: s)
        }
      }
    }
    .onAppear { vm.configure(db: db); vm.refresh() }
  }
}
