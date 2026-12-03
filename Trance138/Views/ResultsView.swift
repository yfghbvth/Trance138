import SwiftUI

struct ResultsView: View {
  let summary: ResultsSummary
  @Environment(Router.self) private var router
  @Environment(DatabaseService.self) private var db
  @Environment(LocalizationService.self) private var loc
  @Environment(\.colorScheme) private var scheme

  private var levelName: String { loc.t(LevelCatalog[summary.levelId]?.nameKey ?? "") }

  var body: some View {
    ZStack {
      NeonBackground()
      ScrollView {
        VStack(spacing: 18) {
          Text(loc.t(summary.won ? "results.win" : "results.fail"))
            .font(.system(.title, design: .rounded).weight(.black))
            .foregroundStyle(summary.won ? Neon.lane(0, scheme) : Neon.lane(1, scheme))
            .shadow(color: (summary.won ? Neon.lane(0, scheme) : Neon.lane(1, scheme)).opacity(0.7), radius: 12)
          Text(levelName).font(.system(.subheadline, design: .monospaced)).foregroundStyle(.secondary)
          GradeBadge(grade: summary.grade)
          VStack(spacing: 4) {
            Text(loc.t("results.score")).font(.system(size: 10, design: .monospaced)).foregroundStyle(.secondary)
            Text(summary.score.formatted(.number.locale(loc.locale)))
              .font(.system(size: 44, weight: .black, design: .monospaced))
            if summary.isRecord {
              Text(loc.t("results.newRecord"))
                .font(.system(.headline, design: .rounded).weight(.heavy))
                .foregroundStyle(Neon.lane(3, scheme))
                .shadow(color: Neon.lane(3, scheme).opacity(0.8), radius: 8)
            }
          }
          VStack(spacing: 10) {
            row("results.sessionBest", summary.sessionBest.formatted(.number.locale(loc.locale)))
            row("results.allTimeBest", (db.best(levelId: summary.levelId) ?? summary.score).formatted(.number.locale(loc.locale)))
            row("results.maxCombo", "×\(summary.maxCombo)")
            row("results.accuracy", summary.accuracy.formatted(.number.precision(.fractionLength(1)).locale(loc.locale)) + "%")
              row("results.meanOffset",
                  "\(summary.meanOffsetMs > 0 ? "+" : "")\(summary.meanOffsetMs) ms · " +
                  loc.t(summary.meanOffsetMs >= 0 ? "results.late" : "results.early"))
              if abs(summary.meanOffsetMs) >= 8 {
                Button(loc.t("results.applyOffset")) {
                  db.setOffset(max(-300, min(300, summary.meanOffsetMs)))
                }
                .buttonStyle(.bordered)
              }
          }
          .neonCard(scheme)
          LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            stat("judge.perfect", summary.perfect, .perfect)
            stat("judge.great", summary.great, .great)
            stat("judge.good", summary.good, .good)
            stat("judge.miss", summary.miss, .miss)
          }
          .neonCard(scheme)
          Button { router.replay(summary.levelId) } label: {
            Label(loc.t("results.replay"), systemImage: "arrow.counterclockwise").frame(maxWidth: .infinity)
          }
          .buttonStyle(.borderedProminent)
          Button { router.exitToSets() } label: {
            Text(loc.t("results.back")).frame(maxWidth: .infinity)
          }
          .buttonStyle(.bordered)
        }
        .padding(20)
      }
    }
    .toolbar(.hidden, for: .navigationBar)
    .navigationBarBackButtonHidden(true)
  }

  private func row(_ key: String, _ value: String) -> some View {
    HStack {
      Text(loc.t(key)).foregroundStyle(.secondary)
      Spacer()
      Text(value).font(.system(.body, design: .monospaced).weight(.semibold))
    }
    .font(.subheadline)
  }

  private func stat(_ key: String, _ n: Int, _ j: Judgment) -> some View {
    VStack(spacing: 2) {
      Text(loc.t(key)).font(.system(size: 10, design: .monospaced)).foregroundStyle(Neon.judge(j, scheme))
      Text("\(n)").font(.system(.title3, design: .monospaced).weight(.bold))
    }
    .frame(maxWidth: .infinity)
  }
}
