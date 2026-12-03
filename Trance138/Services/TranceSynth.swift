import AVFoundation

enum TranceSynth {
  static func renderTrack(level: LevelDescriptor, chart: Chart, sampleRate sr: Double) -> AVAudioPCMBuffer {
    let spb = 60.0 / 138.0
    let n = Int(level.duration * sr)
    let fmt = AVAudioFormat(standardFormatWithSampleRate: sr, channels: 1)!
    let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: AVAudioFrameCount(n))!
    buf.frameLength = AVAudioFrameCount(n)
    let p = buf.floatChannelData![0]
    memset(p, 0, n * MemoryLayout<Float>.size)

    let bassRoots = [45.0, 41.0, 48.0, 43.0]                      // A2 F2 C3 G2
    let chords: [[Double]] = [[57, 60, 64], [53, 57, 60], [60, 64, 67], [55, 59, 62]]
    let mid = level.bars / 2
    func hz(_ midi: Double) -> Double { 440 * pow(2, (midi - 69) / 12) }

    for bar in 0..<level.bars {
      let brk = bar >= mid && bar < mid + 2
      let ci = bar % 4
      for beat in 0..<4 {
        let t = (Double(bar) * 4 + Double(beat)) * spb
        if !brk { kick(p, n, t, sr); hat(p, n, t + spb * 0.5, sr) }
        bass(p, n, t + spb * 0.5, hz(bassRoots[ci]), sr)
      }
      if bar >= 2 { stab(p, n, Double(bar) * 4 * spb, chords[ci].map(hz), sr, soft: brk) }
    }
      // keysound: каждая нота чарта звучит арп-лидом — тапаешь в реальную мелодию
      for nt in chart.notes {
        let bar = Int(nt.time / (4 * spb)) % 4
        let tones = chords[bar]
        let midi = nt.lane == 3 ? tones[0] + 12 : tones[min(nt.lane, 2)]
        pluck(p, n, nt.time, hz(midi), sr)
      }
    let fade = Int(0.8 * sr)
    for i in 0..<n {
      var x = tanhf(1.3 * p[i]) * 0.85
      if i > n - fade { x *= Float(n - i) / Float(fade) }
      p[i] = x
    }
    return buf
  }

  static func renderClick(sampleRate sr: Double) -> AVAudioPCMBuffer {
    let n = Int(0.03 * sr)
    let buf = AVAudioPCMBuffer(pcmFormat: AVAudioFormat(standardFormatWithSampleRate: sr, channels: 1)!,
                               frameCapacity: AVAudioFrameCount(n))!
    buf.frameLength = AVAudioFrameCount(n)
    let p = buf.floatChannelData![0]
    for i in 0..<n {
      let t = Double(i) / sr
      p[i] = Float(sin(2 * .pi * 1900 * t) * exp(-t * 150) * 0.6)
    }
    return buf
  }

  static func renderMiss(sampleRate sr: Double) -> AVAudioPCMBuffer {
    let n = Int(0.12 * sr)
    let buf = AVAudioPCMBuffer(pcmFormat: AVAudioFormat(standardFormatWithSampleRate: sr, channels: 1)!,
                               frameCapacity: AVAudioFrameCount(n))!
    buf.frameLength = AVAudioFrameCount(n)
    let p = buf.floatChannelData![0]
    var seed: UInt64 = 7, lp = 0.0
    let a = 1 - exp(-2 * Double.pi * 600 / sr)
    for i in 0..<n {
      let t = Double(i) / sr
      seed = seed &* 6364136223846793005 &+ 1442695040888963407
      let x = Double(seed >> 11) / Double(1 << 53) * 2 - 1
      lp += a * (x - lp)
      p[i] = Float(lp * exp(-t * 28) * 0.9)
    }
    return buf
  }

  // MARK: voices
    private static func pluck(_ p: UnsafeMutablePointer<Float>, _ n: Int, _ t0: Double, _ f: Double, _ sr: Double) {
      let s = Int(t0 * sr); guard s >= 0, s < n else { return }
      let len = min(Int(0.28 * sr), n - s)
      var ph0 = 0.0, ph1 = 0.0, lp = 0.0
      let a = 1 - exp(-2 * Double.pi * 3600 / sr)
      for k in 0..<len {
        let t = Double(k) / sr
        ph0 = (ph0 + f * 0.997 / sr).truncatingRemainder(dividingBy: 1)
        ph1 = (ph1 + f * 1.003 / sr).truncatingRemainder(dividingBy: 1)
        let x = ((2 * ph0 - 1) + (2 * ph1 - 1)) * 0.5
        lp += a * (x - lp)
        p[s + k] += Float(lp * exp(-t * 13) * min(1, t / 0.003) * 0.34)
      }
    }
    
  private static func kick(_ p: UnsafeMutablePointer<Float>, _ n: Int, _ t0: Double, _ sr: Double) {
    let s = Int(t0 * sr); guard s >= 0, s < n else { return }
    let len = min(Int(0.35 * sr), n - s)
    var ph = 0.0
    for k in 0..<len {
      let t = Double(k) / sr
      ph += 2 * .pi * (42 + 115 * exp(-t * 34)) / sr
      p[s + k] += Float(sin(ph) * exp(-t * 8) * 0.95)
    }
  }

  private static func bass(_ p: UnsafeMutablePointer<Float>, _ n: Int, _ t0: Double, _ f: Double, _ sr: Double) {
    let s = Int(t0 * sr); guard s >= 0, s < n else { return }
    let len = min(Int(0.20 * sr), n - s)
    var ph = 0.0, lp = 0.0
    let a = 1 - exp(-2 * Double.pi * 750 / sr)
    for k in 0..<len {
      let t = Double(k) / sr
      ph = (ph + f / sr).truncatingRemainder(dividingBy: 1)
      lp += a * ((2 * ph - 1) - lp)
      p[s + k] += Float(lp * exp(-t * 15) * 0.5)
    }
  }

  private static func hat(_ p: UnsafeMutablePointer<Float>, _ n: Int, _ t0: Double, _ sr: Double) {
    let s = Int(t0 * sr); guard s >= 0, s < n else { return }
    let len = min(Int(0.06 * sr), n - s)
    var seed: UInt64 = UInt64(s) | 1, prev = 0.0
    for k in 0..<len {
      let t = Double(k) / sr
      seed = seed &* 6364136223846793005 &+ 1442695040888963407
      let x = Double(seed >> 11) / Double(1 << 53) * 2 - 1
      let hp = x - prev; prev = x
      p[s + k] += Float(hp * exp(-t * 75) * 0.22)
    }
  }

  private static func stab(_ p: UnsafeMutablePointer<Float>, _ n: Int, _ t0: Double,
                           _ freqs: [Double], _ sr: Double, soft: Bool) {
    let s = Int(t0 * sr); guard s >= 0, s < n else { return }
    let len = min(Int((soft ? 1.2 : 0.7) * sr), n - s)
    var ph = [Double](repeating: 0, count: freqs.count * 2)
    var lp = 0.0
    let a = 1 - exp(-2 * Double.pi * 2400 / sr)
    let decay = soft ? 2.2 : 4.8
    for k in 0..<len {
      let t = Double(k) / sr
      var sum = 0.0
      for (i, f) in freqs.enumerated() {
        for d in 0..<2 {
          let j = i * 2 + d
          ph[j] = (ph[j] + f * (d == 0 ? 0.996 : 1.004) / sr).truncatingRemainder(dividingBy: 1)
          sum += 2 * ph[j] - 1
        }
      }
      lp += a * (sum / 6 - lp)
      let env = exp(-t * decay) * min(1, t / 0.005)
      p[s + k] += Float(lp * env * 0.22)
    }
  }
}
