import Foundation
import Observation
import GRDB

@MainActor
@Observable
final class DatabaseService {
  private let queue: DatabaseQueue
  private(set) var offsetMs: Int = 0
  private(set) var speed: NoteSpeed = .normal

  var offsetSec: Double { Double(offsetMs) / 1000.0 }
  var speedFactor: Double { speed.factor }

  init() throws {
    let dir = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                          appropriateFor: nil, create: true)
    queue = try DatabaseQueue(path: dir.appendingPathComponent("trance138.sqlite").path)
    var m = DatabaseMigrator()
    m.registerMigration("v1") { db in
      try db.create(table: "record") { t in
        t.autoIncrementedPrimaryKey("id")
        t.column("levelId", .text).notNull()
        t.column("score", .integer).notNull()
        t.column("maxCombo", .integer).notNull()
        t.column("accuracy", .double).notNull()
        t.column("grade", .text).notNull()
        t.column("date", .datetime).notNull()
      }
      try db.create(table: "draft") { t in
        t.primaryKey("id", .integer)
        t.column("payload", .text).notNull()
      }
      try db.create(table: "gameSetting") { t in
        t.primaryKey("key", .text)
        t.column("value", .text).notNull()
      }
    }
    try m.migrate(queue)
    offsetMs = Int(try getKV("offsetMs") ?? "0") ?? 0
    speed = NoteSpeed(rawValue: try getKV("speed") ?? "") ?? .normal
  }

  // MARK: Records
  func saveRecord(_ s: ResultsSummary) {
    try? queue.write { db in
      try RecordEntry(id: nil, levelId: s.levelId, score: s.score, maxCombo: s.maxCombo,
                      accuracy: s.accuracy, grade: s.grade, date: s.date).insert(db)
    }
  }
  func records(levelId: String?) -> [RecordEntry] {
    (try? queue.read { db in
      let q = RecordEntry.order(Column("date").desc)
      return try (levelId.map { q.filter(Column("levelId") == $0) } ?? q).fetchAll(db)
    }) ?? []
  }
  func best(levelId: String) -> Int? {
    try? queue.read { db in
      let row = try Row.fetchOne(db, sql: "SELECT MAX(score) AS best FROM record WHERE levelId = ?",
                                 arguments: [levelId])
      let b: Int? = row?["best"]
      return b
    } ?? nil
  }
  func clearRecords() { _ = try? queue.write { db in try RecordEntry.deleteAll(db) } }

  // MARK: Draft
  func saveDraft(_ s: DraftState) {
    guard let data = try? JSONEncoder().encode(s), let json = String(data: data, encoding: .utf8) else { return }
    _ = try? queue.write { db in try DraftRow(id: 1, payload: json).save(db) }
  }
  func loadDraft() -> DraftState? {
    try? queue.read { db in
      guard let row = try DraftRow.fetchOne(db, key: 1) else { return nil }
      return try JSONDecoder().decode(DraftState.self, from: Data(row.payload.utf8))
    } ?? nil
  }
  func clearDraft() { _ = try? queue.write { db in try DraftRow.deleteOne(db, key: 1) } }

  // MARK: Game settings (SQLite, не Preferences)
  private func getKV(_ key: String) throws -> String? {
    try queue.read { db in try KVRow.fetchOne(db, key: key)?.value }
  }
  func setOffset(_ ms: Int) {
    offsetMs = ms
    _ = try? queue.write { db in try KVRow(key: "offsetMs", value: String(ms)).save(db) }
  }
  func setSpeed(_ s: NoteSpeed) {
    speed = s
    _ = try? queue.write { db in try KVRow(key: "speed", value: s.rawValue).save(db) }
  }
}

@MainActor
@Observable
final class SessionStore {
  var best: [String: Int] = [:]
  func updateBest(levelId: String, score: Int) -> Int {
    let b = max(best[levelId] ?? 0, score)
    best[levelId] = b
    return b
  }
}
