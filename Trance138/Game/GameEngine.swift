import SwiftUI
import Observation
import UIKit

@MainActor
@Observable
final class GameEngine {
  enum State { case idle, running, paused, finished }
    static let perfectWin = 0.06, greatWin = 0.11, goodWin = 0.16
    @ObservationIgnored var popupDelta = 0.0
    @ObservationIgnored private var errSum = 0.0
    @ObservationIgnored private var errCount = 0

  let conductor: AudioConductor
  let db: DatabaseService
  let level: LevelDescriptor
  let chart: Chart

  var state: State = .idle
  var score = 0
  var combo = 0
  var maxCombo = 0
  var gauge = 40.0
  var counts = Counts()

  @ObservationIgnored var songTime = 0.0
  @ObservationIgnored var resolved = Set<Int>()
  @ObservationIgnored var laneFlash = [Double](repeating: -9, count: 4)
  @ObservationIgnored var popup: (j: Judgment, at: Double)?
  @ObservationIgnored private var scanIndex = 0
  @ObservationIgnored private var lastAutosave = 0.0

  var onFinish: ((ResultsSummary) -> Void)?
  var onAutosave: (() -> Void)?
  private let impact = UIImpactFeedbackGenerator(style: .rigid)

  init(level: LevelDescriptor, conductor: AudioConductor, db: DatabaseService) {
    self.level = level; self.conductor = conductor; self.db = db
    chart = ChartGenerator.generate(level)
  }

  func apply(_ d: DraftState) {
    score = d.score; combo = d.combo; maxCombo = d.maxCombo; gauge = d.gauge; counts = d.counts
    resolved = Set(d.resolved)
    for (i, n) in chart.notes.enumerated() where n.time <= d.time + 0.25 { resolved.insert(i) }
    songTime = d.time
  }

  func begin() {
    conductor.play(from: songTime)
    state = .running
    impact.prepare()
  }

  func tick() {
    guard state == .running else { return }
    songTime = conductor.currentTime
    while scanIndex < chart.notes.count {
      let n = chart.notes[scanIndex]
      if resolved.contains(scanIndex) { scanIndex += 1; continue }
      if n.time < songTime - Self.goodWin { registerMiss(scanIndex); scanIndex += 1 } else { break }
      if state != .running { return }
    }
    if songTime >= chart.duration { finish(won: true); return }
    if songTime - lastAutosave > 8 { lastAutosave = songTime; onAutosave?() }
  }

  func tap(lane: Int) {
    guard state == .running else { return }
    laneFlash[lane] = songTime
    let jt = songTime - db.offsetSec
    var i = scanIndex
    while i < chart.notes.count {
      let n = chart.notes[i]
      if n.time > jt + Self.goodWin { break }
      if n.lane == lane, !resolved.contains(i) {
        let d = abs(n.time - jt)
        if d <= Self.goodWin { hit(i, delta: d); return }
      }
      i += 1
    }
  }

  private func hit(_ i: Int, delta: Double) {
    let j: Judgment = delta <= Self.perfectWin ? .perfect : delta <= Self.greatWin ? .great : .good
    resolved.insert(i)
    switch j { case .perfect: counts.perfect += 1; case .great: counts.great += 1; default: counts.good += 1 }
    combo += 1; maxCombo = max(maxCombo, combo)
    score += j.points + min(combo, 50) * 2
    gauge = min(100, gauge + j.gauge)
    popup = (j, songTime)
    popupDelta = (songTime - db.offsetSec) - chart.notes[i].time   // + = поздно
    errSum += popupDelta; errCount += 1
    if j != .good { impact.impactOccurred(intensity: j == .perfect ? 1 : 0.6) }
    conductor.playHit()
  }

  private func registerMiss(_ i: Int) {
    resolved.insert(i)
    counts.miss += 1
    combo = 0
    gauge -= 9
    popup = (.miss, songTime)
    conductor.playMiss()
    if gauge <= 0 { gauge = 0; finish(won: false) }
  }

  func pause() { guard state == .running else { return }; conductor.pause(); state = .paused }
  func resume() { guard state == .paused else { return }; conductor.resume(); state = .running }

  func restart() {
    errSum = 0; errCount = 0; popupDelta = 0
    score = 0; combo = 0; maxCombo = 0; gauge = 40; counts = Counts()
    resolved = []; scanIndex = 0; songTime = 0; popup = nil; lastAutosave = 0
    conductor.play(from: 0)
    state = .running
  }

  private func finish(won: Bool) {
    guard state != .finished else { return }
    state = .finished
    conductor.pause()
    let judged = counts.total
    let acc = judged > 0
      ? Double(counts.perfect * 300 + counts.great * 200 + counts.good * 100) / Double(judged * 300) * 100 : 0
    let grade = !won ? "F" : acc >= 95 ? "S" : acc >= 88 ? "A" : acc >= 75 ? "B" : acc >= 60 ? "C" : "D"
    let meanMs = errCount > 0 ? Int((errSum / Double(errCount) * 1000).rounded()) : 0
    onFinish?(ResultsSummary(levelId: level.id, score: score, maxCombo: maxCombo,
                             perfect: counts.perfect, great: counts.great, good: counts.good, miss: counts.miss,
                             accuracy: acc, grade: grade, won: won, date: Date()))
  }

  func snapshot() -> DraftState {
    DraftState(levelId: level.id, time: songTime, score: score, combo: combo, maxCombo: maxCombo,
               gauge: gauge, counts: counts, resolved: resolved.sorted(), savedAt: Date())
  }
}
