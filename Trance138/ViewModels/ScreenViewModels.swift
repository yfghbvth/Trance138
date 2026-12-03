import SwiftUI
import Observation

@MainActor
@Observable
final class LevelSelectViewModel {
  private var db: DatabaseService!
  var draft: DraftState?
  var bests: [String: Int] = [:]

  func configure(db: DatabaseService) { self.db = db }
  func refresh() {
    draft = db.loadDraft()
    bests = [:]
    for l in LevelCatalog.all { if let b = db.best(levelId: l.id) { bests[l.id] = b } }
  }
  var draftLevel: LevelDescriptor? { draft.flatMap { LevelCatalog[$0.levelId] } }
}

@MainActor
@Observable
final class RecordsViewModel {
  private var db: DatabaseService!
  var entries: [RecordEntry] = []
  var filter: String? { didSet { reload() } }

  func configure(db: DatabaseService) { self.db = db; reload() }
  func reload() { entries = db.records(levelId: filter) }
}

@MainActor
@Observable
final class SettingsViewModel {
  private let prefs: PreferencesService
  private let db: DatabaseService
  private let loc: LocalizationService
  var confirmClearRecords = false
  var confirmClearDraft = false

  init(prefs: PreferencesService, db: DatabaseService, loc: LocalizationService) {
    self.prefs = prefs
    self.db = db
    self.loc = loc
  }

  var themeMode: ThemeMode {
    get { prefs.themeMode } set { prefs.themeMode = newValue }
  }
  var scheduleEnabled: Bool {
    get { prefs.scheduleEnabled } set { prefs.scheduleEnabled = newValue }
  }
  var lightMinutes: Int {
    get { prefs.lightMinutes } set { prefs.lightMinutes = newValue }
  }
  var darkMinutes: Int {
    get { prefs.darkMinutes } set { prefs.darkMinutes = newValue }
  }
  var language: AppLanguage {
    get { prefs.language } set { prefs.language = newValue; loc.apply(newValue) }
  }
  var soundOn: Bool {
    get { prefs.soundOn } set { prefs.soundOn = newValue }
  }
  var volume: Double {
    get { prefs.volume } set { prefs.volume = newValue }
  }
  var offsetMs: Int {
    get { db.offsetMs } set { db.setOffset(newValue) }
  }
  var speed: NoteSpeed {
    get { db.speed } set { db.setSpeed(newValue) }
  }

  func clearRecords() { db.clearRecords() }
  func clearDraft() { db.clearDraft() }
}
