import SwiftUI
import Observation

@MainActor
@Observable
final class GameViewModel {
  private(set) var engine: GameEngine?
  var isLoading = false
  var showPause = false
  private(set) var started = false
  private var exiting = false
  private var levelId = ""
  private var shouldResume = false
  private var db: DatabaseService!
  private var prefs: PreferencesService!
  private var conductor: AudioConductor!
  private var router: Router!
  private var session: SessionStore!

  func configure(levelId: String, resume: Bool, db: DatabaseService, prefs: PreferencesService,
                 conductor: AudioConductor, router: Router, session: SessionStore) {
    guard !started, engine == nil else { return }
    self.levelId = levelId; self.shouldResume = shouldResume
    self.db = db; self.prefs = prefs; self.conductor = conductor; self.router = router; self.session = session
    let e = GameEngine(level: LevelCatalog[levelId]!, conductor: conductor, db: db)
    e.onFinish = { [weak self] s in self?.handleFinish(s) }
    e.onAutosave = { [weak self] in self?.saveDraft() }
    engine = e
    applyVolume()
  }

  func start() async {
    guard let engine, !started else { return }
    isLoading = true
    await conductor.prepare(engine.level, chart: engine.chart)
    var restored = false
    if shouldResume, let d = db.loadDraft(), d.levelId == levelId { engine.apply(d); restored = true }
    engine.begin()
    if restored { engine.pause(); showPause = true }
    started = true
    isLoading = false
  }

  func tick() { engine?.tick() }
  func tap(_ lane: Int) { engine?.tap(lane: lane) }

  func pause() { engine?.pause(); saveDraft(); showPause = true }
  func resume() { engine?.resume(); showPause = false }
  func restart() { engine?.restart(); showPause = false }
  func resumeIfPaused() {
    if !exiting, engine?.state == .paused { resume() }
  }

  func saveAndExit() {
    exiting = true
    saveDraft()
    showPause = false
    router.exitToSets()
  }

  func saveDraft() {
    guard started, let e = engine, e.state != .finished else { return }
    db.saveDraft(e.snapshot())
  }

  func onDisappear() { saveDraft() }

  func handleScene(_ phase: ScenePhase) {
    guard phase != .active, engine?.state == .running else { return }
    engine?.pause()
    saveDraft()
    showPause = true
  }

  func applyVolume() {
    conductor?.applyVolume(on: prefs.soundOn, volume: Float(prefs.volume))
  }

  private func handleFinish(_ s: ResultsSummary) {
    var s = s
    s.sessionBest = session.updateBest(levelId: s.levelId, score: s.score)
    s.isRecord = s.score > (db.best(levelId: s.levelId) ?? -1)
    db.saveRecord(s)
    db.clearDraft()
    router.finish(s)
  }
}
