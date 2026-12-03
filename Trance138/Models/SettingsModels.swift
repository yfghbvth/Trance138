import Foundation
import GRDB

enum ThemeMode: String, CaseIterable, Identifiable {
  case system, light, dark
  var id: String { rawValue }
  var key: String { "theme.\(rawValue)" }
}

enum AppLanguage: String, CaseIterable, Identifiable {
  case system, ru, en
  var id: String { rawValue }
  var key: String { "lang.\(rawValue)" }
}

enum NoteSpeed: String, CaseIterable, Identifiable {
  case slow, normal, fast
  var id: String { rawValue }
  var key: String { "speed.\(rawValue)" }
  var factor: Double { switch self { case .slow: 1.25; case .normal: 1.0; case .fast: 0.8 } }
}

struct RecordEntry: Codable, FetchableRecord, PersistableRecord {
  static let databaseTableName = "record"
  var id: Int64?
  var levelId: String, score: Int, maxCombo: Int
  var accuracy: Double, grade: String, date: Date
}

struct DraftRow: Codable, FetchableRecord, PersistableRecord {
  static let databaseTableName = "draft"
  var id: Int
  var payload: String
}

struct KVRow: Codable, FetchableRecord, PersistableRecord {
  static let databaseTableName = "gameSetting"
  var key: String
  var value: String
}
