import AVFoundation
import QuartzCore
import Observation

@MainActor
@Observable
final class AudioConductor {
  enum State { case idle, playing, paused }
  private let engine = AVAudioEngine()
  private let music = AVAudioPlayerNode()
  private let sfx = AVAudioPlayerNode()
  private var buffer: AVAudioPCMBuffer?
  private var clickBuf: AVAudioPCMBuffer?
  private var missBuf: AVAudioPCMBuffer?
  private(set) var levelId: String?
  private(set) var state: State = .idle
  private(set) var outputLatencyMs: Int = 0
  @ObservationIgnored private var latency: Double = 0
  private var offset = 0.0
  private var pausedAt = 0.0
  private var wallAnchor = 0.0
  private var audioOK = false
  private var setupDone = false
  private let sr = 44100.0

  func prepare(_ level: LevelDescriptor, chart: Chart) async {
    if levelId == level.id, buffer != nil { return }
    music.stop(); state = .idle; offset = 0; pausedAt = 0
    let rate = sr
    buffer = await Task.detached(priority: .userInitiated) {
      TranceSynth.renderTrack(level: level, chart: chart, sampleRate: rate)
    }.value
    levelId = level.id
    setupIfNeeded()
  }

  private func setupIfNeeded() {
    guard !setupDone else { return }
    setupDone = true
    do {
      let s = AVAudioSession.sharedInstance()
      try s.setCategory(.playback, mode: .default)
      try s.setPreferredIOBufferDuration(0.005)
      try s.setActive(true)
      refreshLatency()
      let fmt = AVAudioFormat(standardFormatWithSampleRate: sr, channels: 1)!
      engine.attach(music); engine.attach(sfx)
      engine.connect(music, to: engine.mainMixerNode, format: fmt)
      engine.connect(sfx, to: engine.mainMixerNode, format: fmt)
      clickBuf = TranceSynth.renderClick(sampleRate: sr)
      missBuf = TranceSynth.renderMiss(sampleRate: sr)
      sfx.volume = 0.5
      try engine.start()
      audioOK = true
      NotificationCenter.default.addObserver(forName: AVAudioSession.routeChangeNotification,
                                             object: nil, queue: .main) { [weak self] _ in
        guard let self else { return }
        Task { @MainActor in self.refreshLatency() }
      }
    } catch { audioOK = false }
  }

  func refreshLatency() {
    let s = AVAudioSession.sharedInstance()
    latency = s.outputLatency + s.ioBufferDuration
    outputLatencyMs = Int((latency * 1000).rounded())
  }

  var currentTime: Double {
    switch state {
    case .idle: return offset
    case .paused: return pausedAt
    case .playing:
      if audioOK {
        if let rt = music.lastRenderTime, let pt = music.playerTime(forNodeTime: rt), pt.sampleRate > 0 {
          // слышимая позиция = отрендеренная минус задержка тракта
          return max(0, offset + Double(pt.sampleTime) / pt.sampleRate - latency)
        }
        return offset
      }
      return max(0, CACurrentMediaTime() - wallAnchor - latency)
    }
  }

  func play(from t: Double) {
    guard let buffer else { return }
    music.stop()
    offset = t; pausedAt = t
    if audioOK {
      let start = AVAudioFramePosition(min(max(0, t * sr), Double(buffer.frameLength - 1)))
      if start == 0 {
        music.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
      } else {
        let frames = AVAudioFrameCount(AVAudioFramePosition(buffer.frameLength) - start)
        if let s = Self.slice(buffer, from: start, frames: frames) {
          music.scheduleBuffer(s, at: nil, options: [], completionHandler: nil)
        }
      }
      music.play()
    } else {
      wallAnchor = CACurrentMediaTime() - t
    }
    state = .playing
  }

  private static func slice(_ src: AVAudioPCMBuffer, from start: AVAudioFramePosition,
                            frames: AVAudioFrameCount) -> AVAudioPCMBuffer? {
    guard frames > 0,
          let dst = AVAudioPCMBuffer(pcmFormat: src.format, frameCapacity: frames),
          let s = src.floatChannelData, let d = dst.floatChannelData else { return nil }
    dst.frameLength = frames
    for ch in 0..<Int(src.format.channelCount) {
      memcpy(d[ch], s[ch] + Int(start), Int(frames) * MemoryLayout<Float>.size)
    }
    return dst
  }

  func pause() {
    guard state == .playing else { return }
    pausedAt = currentTime
    if audioOK { music.pause() }
    state = .paused
  }

  func resume() {
    guard state == .paused else { return }
    if audioOK { music.play() } else { wallAnchor = CACurrentMediaTime() - pausedAt }
    state = .playing
  }

  func applyVolume(on: Bool, volume: Float) { engine.mainMixerNode.outputVolume = on ? volume : 0 }
  func playHit() { playSFX(clickBuf) }
  func playMiss() { playSFX(missBuf) }
  private func playSFX(_ b: AVAudioPCMBuffer?) {
    guard audioOK, let b else { return }
    sfx.stop()
    sfx.scheduleBuffer(b, at: nil, options: [], completionHandler: nil)
    sfx.play()
  }
}
