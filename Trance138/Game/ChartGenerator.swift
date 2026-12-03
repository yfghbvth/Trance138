import Foundation

struct SeededRNG: RandomNumberGenerator {
  var state: UInt64
  init(seed: UInt64) { state = seed }
  mutating func next() -> UInt64 {
    state = state &* 6364136223846793005 &+ 1442695040888963407
    return state
  }
}

enum ChartGenerator {
  static func generate(_ l: LevelDescriptor) -> Chart {
    var rng = SeededRNG(seed: l.seed)
    let spb = 60.0 / 138.0
    var notes: [Note] = []
    var lastLane = -1, lastTime = -9.0
    let mid = l.bars / 2

    for bar in 2..<(l.bars - 1) {
      let brk = bar >= mid && bar < mid + 2
      let ramp = bar < 6 ? 0.6 : 1.0
      for e in 0..<8 {
        let t = (Double(bar) * 4 + Double(e) * 0.5) * spb
        let dens = l.density8 * ramp * (brk ? 0.45 : 1.0)
        guard Double.random(in: 0..<1, using: &rng) < dens else { continue }
        var lane = Int.random(in: 0..<4, using: &rng)
        if lane == lastLane && t - lastTime < 0.25 { lane = (lane + 1 + Int.random(in: 0..<3, using: &rng)) % 4 }
        notes.append(Note(id: 0, time: t, lane: lane))
        lastLane = lane; lastTime = t
        if e % 4 == 0, Double.random(in: 0..<1, using: &rng) < l.doubleChance {
          notes.append(Note(id: 0, time: t, lane: (lane + 1 + Int.random(in: 0..<3, using: &rng)) % 4))
        }
        if e % 2 == 0, Double.random(in: 0..<1, using: &rng) < l.sixteenthChance {
          let t2 = t + spb * 0.25
          let lane2 = (lane + 1 + Int.random(in: 0..<3, using: &rng)) % 4
          notes.append(Note(id: 0, time: t2, lane: lane2))
          lastLane = lane2; lastTime = t2
        }
      }
    }
    notes.sort { $0.time < $1.time }
    notes = notes.enumerated().map { Note(id: $0.offset, time: $0.element.time, lane: $0.element.lane) }
    return Chart(notes: notes, duration: l.duration, spb: spb)
  }
}
