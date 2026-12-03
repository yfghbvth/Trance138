import SwiftUI
import SpriteKit
import UIKit

final class PlayfieldHostView: SKView {
  var pendingScene: PlayfieldScene?
  private var presented = false

  override func didMoveToWindow() {
    super.didMoveToWindow()
    isPaused = false
    setNeedsLayout()
  }

  override func layoutSubviews() {
    super.layoutSubviews()
    isPaused = false
    guard bounds.width > 0, bounds.height > 0 else { return }
    if !presented, let s = pendingScene {
      presented = true
      s.scaleMode = .resizeFill
      s.size = bounds.size          // размер валиден ДО презентации → didMove сразу собирает поле
      presentScene(s)
    } else if let s = scene as? PlayfieldScene, s.size != bounds.size {
      s.size = bounds.size          // поворот / ресайз → didChangeSize → пересборка
    }
  }
}

struct Playfield: UIViewRepresentable {
  let scene: PlayfieldScene

  func makeUIView(context: Context) -> PlayfieldHostView {
    let v = PlayfieldHostView()
    v.pendingScene = scene
    v.allowsTransparency = false
    v.isMultipleTouchEnabled = true
    v.preferredFramesPerSecond = 60
    v.ignoresSiblingOrder = true
    v.shouldCullNonVisibleNodes = true
    v.backgroundColor = UIColor(red: 0.02, green: 0, blue: 0.06, alpha: 1)
    v.isPaused = false
    return v
  }

  func updateUIView(_ v: PlayfieldHostView, context: Context) {
    v.pendingScene = scene
    v.isPaused = false
    v.setNeedsLayout()
  }

  static func dismantleUIView(_ v: PlayfieldHostView, coordinator: ()) {
    v.presentScene(nil)
  }
}
