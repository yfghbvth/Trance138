import SpriteKit
import UIKit

final class PlayfieldScene: SKScene {
  var engine: GameEngine?
  var speedFactor: Double = 1.0
  var laneColors: [UIColor] = [.cyan, .magenta, .purple, .green]
  var judgeColors: [UIColor] = [.cyan, .green, .yellow, .magenta]
  var judgeTexts: [String] = ["PERFECT", "GREAT", "GOOD", "MISS"]
  var bgColors: [UIColor] = [UIColor(red: 0.02, green: 0, blue: 0.06, alpha: 1),
                             UIColor(red: 0.04, green: 0.02, blue: 0.19, alpha: 1),
                             UIColor(red: 0.02, green: 0, blue: 0.06, alpha: 1)]

  private var notePool: [SKSpriteNode] = []
  private var noteTextures: [SKTexture] = []
  private var flashNodes: [SKSpriteNode] = []
  private var hitLine: SKSpriteNode!
  private var progress: SKSpriteNode!
  private var judge: SKLabelNode!
  private var built = false

  private var laneW: CGFloat { size.width / 4 }
  private var hitY: CGFloat { size.height > size.width ? 130 : 80 }
  private var topY: CGFloat { size.height - 90 }
  private var canBuild: Bool { size.width >= 80 && size.height >= hitY + 140 }
  private func laneX(_ i: Int) -> CGFloat { laneW * (CGFloat(i) + 0.5) }

  override func didMove(to view: SKView) {
    scaleMode = .resizeFill
    isPaused = false
    view.isPaused = false
    view.allowsTransparency = false
    view.isMultipleTouchEnabled = true
    view.preferredFramesPerSecond = 60
    view.ignoresSiblingOrder = true
    rebuild()
  }

  override func didChangeSize(_ oldSize: CGSize) {
    super.didChangeSize(oldSize)
    guard canBuild, size != oldSize else { return }
    rebuild()
  }

  func applyPalette(lanes: [UIColor], judges: [UIColor], texts: [String], bg: [UIColor]) {
    laneColors = lanes; judgeColors = judges; judgeTexts = texts
    if bg.count >= 2 { bgColors = bg }
    if built { rebuild() }
  }

  private func rebuild() {
    guard canBuild else { return }
    removeAllChildren()
    notePool = []; noteTextures = []; flashNodes = []
    built = true
    backgroundColor = bgColors[0]

    let bg = SKSpriteNode(texture: bgTexture())
    bg.size = size
    bg.position = CGPoint(x: size.width / 2, y: size.height / 2)
    bg.zPosition = -1
    addChild(bg)

    let fieldH = max(1, topY - hitY)
    let glow: CGFloat = 10
    let nw = laneW * 0.72 + glow * 2, nh: CGFloat = 18 + glow * 2
    noteTextures = laneColors.map { noteTexture(color: $0, size: CGSize(width: nw, height: nh), glow: glow) }

    for i in 0..<4 {
      let f = SKSpriteNode(texture: flashTexture(color: laneColors[i]))
      f.anchorPoint = CGPoint(x: 0.5, y: 0)
      f.position = CGPoint(x: laneX(i), y: hitY)
      f.size = CGSize(width: laneW, height: fieldH)
      f.alpha = 0; f.zPosition = 0
      addChild(f); flashNodes.append(f)
    }
    for i in 1..<4 {
      let s = SKSpriteNode(color: UIColor.white.withAlphaComponent(0.12),
                           size: CGSize(width: 1, height: fieldH))
      s.anchorPoint = CGPoint(x: 0.5, y: 0)
      s.position = CGPoint(x: laneW * CGFloat(i), y: hitY)
      s.zPosition = 1
      addChild(s)
    }
    for _ in 0..<48 {
      let s = SKSpriteNode(texture: noteTextures[0])
      s.size = CGSize(width: nw, height: nh)
      s.zPosition = 2; s.isHidden = true
      addChild(s); notePool.append(s)
    }
    hitLine = SKSpriteNode(texture: lineTexture(color: laneColors[0]))
    hitLine.size = CGSize(width: size.width, height: 26)
    hitLine.position = CGPoint(x: size.width / 2, y: hitY)
    hitLine.zPosition = 3
    addChild(hitLine)

    judge = SKLabelNode(fontNamed: "HelveticaNeue-Bold")
    judge.fontSize = 24
    judge.position = CGPoint(x: size.width / 2, y: hitY + 150)
    judge.zPosition = 4; judge.alpha = 0
    addChild(judge)

    let scan = SKSpriteNode(texture: scanTexture())
    scan.size = size
    scan.position = CGPoint(x: size.width / 2, y: size.height / 2)
    scan.zPosition = 5
    addChild(scan)

    progress = SKSpriteNode(color: laneColors[0].withAlphaComponent(0.85), size: CGSize(width: 1, height: 3))
    progress.anchorPoint = CGPoint(x: 0, y: 0.5)
    progress.position = CGPoint(x: 0, y: size.height - 2)
    progress.zPosition = 6
    addChild(progress)
  }

  override func update(_ currentTime: TimeInterval) {
    guard let e = engine else { return }
    if !built {
      guard canBuild else { return }
      rebuild()
    }
    e.tick()
    let t = e.songTime
    let approach = e.level.approach * speedFactor

    progress.size.width = max(1, size.width * min(1, t / e.chart.duration))
    let pulse = 1 - (t / e.chart.spb).truncatingRemainder(dividingBy: 1)
    hitLine.alpha = 0.55 + 0.45 * pulse
    hitLine.size.height = 22 + 10 * pulse

    for i in 0..<4 {
      let age = t - e.laneFlash[i]
      flashNodes[i].alpha = (age >= 0 && age < 0.18) ? (1 - age / 0.18) * 0.30 : 0
    }

    var used = 0
    for (i, n) in e.chart.notes.enumerated() {
      let dt = n.time - t
      if dt > approach { break }
      if dt < -0.2 || e.resolved.contains(i) { continue }
      if used >= notePool.count { break }
      let s = notePool[used]; used += 1
      s.isHidden = false
      s.texture = noteTextures[n.lane]
      s.position = CGPoint(x: laneX(n.lane), y: hitY + CGFloat(dt / approach) * (topY - hitY))
    }
    for k in used..<notePool.count { notePool[k].isHidden = true }

    if let p = e.popup {
      let age = t - p.at
      if age >= 0, age < 0.5 {
        let idx = p.j == .perfect ? 0 : p.j == .great ? 1 : p.j == .good ? 2 : 3
        judge.text = judgeTexts[idx]
        judge.fontColor = judgeColors[idx]
        judge.alpha = 1 - age / 0.5
        judge.position.y = hitY + 150 + CGFloat(age * 40)
      } else { judge.alpha = 0 }
    } else { judge.alpha = 0 }
  }

  override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
    guard let e = engine else { return }
    for touch in touches {
      let x = touch.location(in: self).x
      e.tap(lane: min(3, max(0, Int(x / laneW))))
    }
  }

  // MARK: текстуры пекутся один раз при сборке, дальше чистый GPU
  private func bgTexture() -> SKTexture {
    let fmt = UIGraphicsImageRendererFormat(); fmt.scale = 1
    let sz = CGSize(width: 8, height: max(1, size.height))
    let img = UIGraphicsImageRenderer(size: sz, format: fmt).image { c in
      let cols = bgColors.map { $0.cgColor } as CFArray
      let locs: [CGFloat] = bgColors.count == 3 ? [0, 0.5, 1] : [0, 1]
      let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: cols, locations: locs)!
      c.cgContext.drawLinearGradient(g, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: sz.height), options: [])
    }
    return SKTexture(image: img)
  }

  private func noteTexture(color: UIColor, size: CGSize, glow: CGFloat) -> SKTexture {
    let img = UIGraphicsImageRenderer(size: size).image { c in
      let cg = c.cgContext
      let core = CGRect(x: glow, y: glow, width: size.width - glow * 2, height: size.height - glow * 2)
      let p = UIBezierPath(roundedRect: core, cornerRadius: 8)
      cg.setShadow(offset: .zero, blur: 9, color: color.withAlphaComponent(0.95).cgColor)
      color.setFill(); p.fill()
      cg.setShadow(offset: .zero, blur: 0, color: nil)
      UIColor.white.withAlphaComponent(0.55).setStroke(); p.lineWidth = 1; p.stroke()
    }
    return SKTexture(image: img)
  }

  private func lineTexture(color: UIColor) -> SKTexture {
    let img = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 28)).image { c in
      let cg = c.cgContext
      cg.setShadow(offset: .zero, blur: 7, color: color.cgColor)
      color.setFill()
      cg.fill(CGRect(x: 0, y: 13, width: 8, height: 2))
      cg.fill(CGRect(x: 0, y: 13, width: 8, height: 2))
    }
    return SKTexture(image: img)
  }

  private func flashTexture(color: UIColor) -> SKTexture {
    let img = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 128)).image { c in
      let colors = [color.withAlphaComponent(0).cgColor, color.cgColor] as CFArray
      let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1])!
      c.cgContext.drawLinearGradient(g, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: 128), options: [])
    }
    return SKTexture(image: img)
  }

  private func scanTexture() -> SKTexture {
    let fmt = UIGraphicsImageRendererFormat(); fmt.scale = 1
    let sz = CGSize(width: 8, height: max(1, size.height))
    let img = UIGraphicsImageRenderer(size: sz, format: fmt).image { c in
      UIColor.black.withAlphaComponent(0.07).setFill()
      var y: CGFloat = 0
      while y < sz.height { c.fill(CGRect(x: 0, y: y, width: 8, height: 1)); y += 3 }
    }
    let t = SKTexture(image: img)
    t.filteringMode = .nearest
    return t
  }
}
