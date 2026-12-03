import Foundation

struct Note: Hashable { let id: Int; let time: Double; let lane: Int }
struct Chart { let notes: [Note]; let duration: Double; let spb: Double }

struct LevelDescriptor: Identifiable {
  let id: String, nameKey: String, descKey: String
  let bars: Int, stars: Int, seed: UInt64
  let density8: Double, sixteenthChance: Double, doubleChance: Double, approach: Double
  var duration: Double { Double(bars) * 4 * (60.0 / 138.0) + 1.5 }
}

enum LevelCatalog {
  static let all: [LevelDescriptor] = [
    .init(id: "warmup", nameKey: "level.warmup.name", descKey: "level.warmup.desc",
          bars: 32, stars: 1, seed: 138, density8: 0.52, sixteenthChance: 0, doubleChance: 0, approach: 1.9),
    .init(id: "peak", nameKey: "level.peak.name", descKey: "level.peak.desc",
          bars: 48, stars: 2, seed: 2000, density8: 0.66, sixteenthChance: 0.14, doubleChance: 0.05, approach: 1.5),
    .init(id: "anthem", nameKey: "level.anthem.name", descKey: "level.anthem.desc",
          bars: 64, stars: 3, seed: 1999, density8: 0.78, sixteenthChance: 0.26, doubleChance: 0.10, approach: 1.18)
  ]
  static subscript(id: String) -> LevelDescriptor? { all.first { $0.id == id } }
}

enum Judgment {
  case perfect, great, good, miss
  var key: String {
    switch self { case .perfect: "judge.perfect"; case .great: "judge.great"; case .good: "judge.good"; case .miss: "judge.miss" }
  }
  var points: Int { switch self { case .perfect: 300; case .great: 200; case .good: 100; case .miss: 0 } }
  var gauge: Double { switch self { case .perfect: 2.5; case .great: 1.5; case .good: 0.5; case .miss: -9 } }
}

struct Counts: Codable { var perfect = 0, great = 0, good = 0, miss = 0
  var total: Int { perfect + great + good + miss }
}

struct DraftState: Codable {
  var levelId: String, time: Double, score: Int, combo: Int, maxCombo: Int
  var gauge: Double, counts: Counts, resolved: [Int], savedAt: Date
}

struct ResultsSummary: Hashable {
  var levelId: String, score: Int, maxCombo: Int
  var perfect: Int, great: Int, good: Int, miss: Int
  var accuracy: Double, grade: String, won: Bool, date: Date
  var meanOffsetMs: Int = 0
  var isRecord = false, sessionBest = 0
}
