import SwiftUI
import SpriteKit
import UIKit

struct GameView: View {
  let levelId: String
  let resume: Bool
  @Environment(DatabaseService.self) private var db
  @Environment(PreferencesService.self) private var prefs
  @Environment(LocalizationService.self) private var loc
  @Environment(AudioConductor.self) private var conductor
  @Environment(Router.self) private var router
  @Environment(SessionStore.self) private var session
  @Environment(\.colorScheme) private var scheme
  @Environment(\.scenePhase) private var scenePhase
  @Environment(\.verticalSizeClass) private var vSize
  @State private var vm = GameViewModel()
  @State private var scene = PlayfieldScene()
  @FocusState private var focused: Bool

  var body: some View {
    @Bindable var vm = vm
    ZStack {
      NeonBackground(scanlines: false)
      Playfield(scene: scene)
        .ignoresSafeArea()
      VStack(spacing: 0) { hud; Spacer() }
      if vm.isLoading {
        VStack(spacing: 12) {
          ProgressView()
          Text(loc.t("game.loading")).font(.system(.caption, design: .monospaced))
        }
        .padding(24)
        .background(RoundedRectangle(cornerRadius: 16).fill(.ultraThinMaterial))
      }
    }
    .toolbar(.hidden, for: .navigationBar)
    .navigationBarBackButtonHidden(true)
    .focusable().focused($focused).focusEffectDisabled()
    .onKeyPress(phases: .down) { k in
      if k.key == .space { vm.pause(); return .handled }
      if let ch = k.characters.first, let i = ["d": 0, "f": 1, "j": 2, "k": 3][String(ch)] {
        vm.tap(i); return .handled
      }
      return .ignored
    }
    .task {
      vm.configure(levelId: levelId, resume: resume, db: db, prefs: prefs,
                   conductor: conductor, router: router, session: session)
      scene.engine = vm.engine
      scene.speedFactor = db.speedFactor
      applyPalette()
      await vm.start()
      focused = true
    }
    .onChange(of: scheme) { _, _ in applyPalette() }
    .onChange(of: db.speed) { _, _ in scene.speedFactor = db.speedFactor }
    .onDisappear { vm.onDisappear() }
    .onChange(of: scenePhase) { _, p in
      vm.handleScene(p)
      if p == .active { scene.view?.isPaused = false }
    }
    .onChange(of: prefs.soundOn) { _, _ in vm.applyVolume() }
    .onChange(of: prefs.volume) { _, _ in vm.applyVolume() }
    .sheet(isPresented: $vm.showPause, onDismiss: { vm.resumeIfPaused() }) {
      PauseSheet(vm: vm).presentationDetents([.medium])
    }
  }

  private func applyPalette() {
    let lanes = (0..<4).map { UIColor(Neon.lane($0, scheme)) }
    let judges: [UIColor] = [UIColor(Neon.judge(.perfect, scheme)), UIColor(Neon.judge(.great, scheme)),
                             UIColor(Neon.judge(.good, scheme)), UIColor(Neon.judge(.miss, scheme))]
    scene.applyPalette(lanes: lanes, judges: judges,
                       texts: [loc.t("judge.perfect"), loc.t("judge.great"), loc.t("judge.good"), loc.t("judge.miss")],
                       bg: Neon.bg(scheme).map { UIColor($0) })
  }

  private var hud: some View {
    HStack(spacing: 14) {
      Button { vm.pause() } label: { Image(systemName: "pause.circle.fill").font(.title) }
      VStack(alignment: .leading, spacing: 2) {
        Text(loc.t("game.score")).font(.system(size: 9, design: .monospaced)).foregroundStyle(.secondary)
        Text((vm.engine?.score ?? 0).formatted(.number.locale(loc.locale)))
          .font(.system(.title3, design: .monospaced).weight(.bold))
          .contentTransition(.numericText(value: Double(vm.engine?.score ?? 0)))
      }
      Spacer()
      Text("×\(vm.engine?.combo ?? 0)")
        .font(.system(size: vSize == .compact ? 22 : 30, weight: .black, design: .rounded))
        .foregroundStyle(Neon.lane(0, scheme))
        .scaleEffect((vm.engine?.combo ?? 0) > 0 ? 1 : 0.85)
        .animation(.snappy, value: vm.engine?.combo)
      Spacer()
      GeometryReader { g in
        ZStack(alignment: .leading) {
          Capsule().fill(Color.secondary.opacity(0.25))
          Capsule()
            .fill(LinearGradient(colors: [Neon.lane(1, scheme), Neon.lane(0, scheme)],
                                 startPoint: .leading, endPoint: .trailing))
            .frame(width: g.size.width * (vm.engine?.gauge ?? 0) / 100)
        }
      }
      .frame(width: 80, height: 8)
    }
    .padding(.horizontal, 14)
    .padding(.vertical, 6)
  }
}

struct PauseSheet: View {
  let vm: GameViewModel
  @Environment(LocalizationService.self) private var loc

  var body: some View {
    VStack(spacing: 16) {
      Text(loc.t("game.paused"))
        .font(.system(.largeTitle, design: .rounded).weight(.black)).padding(.top, 24)
      Text((vm.engine?.score ?? 0).formatted(.number.locale(loc.locale)))
        .font(.system(.title2, design: .monospaced)).foregroundStyle(.secondary)
      Spacer()
      Button { vm.resume() } label: {
        Label(loc.t("game.resume"), systemImage: "play.fill").frame(maxWidth: .infinity)
      }.buttonStyle(.borderedProminent)
      Button { vm.restart() } label: {
        Label(loc.t("game.restart"), systemImage: "arrow.counterclockwise").frame(maxWidth: .infinity)
      }.buttonStyle(.bordered)
      Button(role: .destructive) { vm.saveAndExit() } label: {
        Label(loc.t("game.exit"), systemImage: "rectangle.portrait.and.arrow.right").frame(maxWidth: .infinity)
      }.buttonStyle(.bordered)
    }
    .padding(24)
  }
}
