import Observation

enum GameRoute: Hashable {
  case play(levelId: String, resume: Bool)
  case results(ResultsSummary)
}

@MainActor
@Observable
final class Router {
  enum Tab: Hashable { case play, records, settings }
  var tab: Tab = .play
  var gamePath: [GameRoute] = []

  func start(_ levelId: String, resume: Bool) { gamePath = [.play(levelId: levelId, resume: resume)] }
  func finish(_ s: ResultsSummary) { gamePath = [.results(s)] }   // игра выкидывается из стека — назад в середину не попасть
  func replay(_ levelId: String) { gamePath = [.play(levelId: levelId, resume: false)] }
  func exitToSets() { gamePath = [] }
}
