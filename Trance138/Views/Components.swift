import SwiftUI
import UIKit

enum Neon {
  static func lane(_ i: Int, _ s: ColorScheme) -> Color {
    let dark: [Color] = [Color(red: 0, green: 0.9, blue: 1), Color(red: 1, green: 0.2, blue: 0.6),
                         Color(red: 0.55, green: 0.35, blue: 1), Color(red: 0.1, green: 1, blue: 0.65)]
    let light: [Color] = [Color(red: 0, green: 0.55, blue: 0.75), Color(red: 0.8, green: 0.1, blue: 0.45),
                          Color(red: 0.4, green: 0.2, blue: 0.85), Color(red: 0, green: 0.6, blue: 0.4)]
    return (s == .dark ? dark : light)[i % 4]
  }
    static func bg(_ s: ColorScheme) -> [Color] {
      s == .dark
        ? [Color(red: 0.02, green: 0, blue: 0.06), Color(red: 0.04, green: 0.02, blue: 0.19), Color(red: 0.02, green: 0, blue: 0.06)]
        : [Color(red: 0.95, green: 0.96, blue: 1), Color(red: 0.9, green: 0.92, blue: 1)]
    }
  static func judge(_ j: Judgment, _ s: ColorScheme) -> Color {
    switch j {
    case .perfect: lane(0, s); case .great: lane(3, s)
    case .good: Color(red: 1, green: 0.8, blue: 0.2); case .miss: lane(1, s)
    }
  }
  static func grade(_ g: String, _ s: ColorScheme) -> Color {
    switch g {
    case "S": lane(0, s); case "A": lane(3, s); case "B": Color(red: 1, green: 0.8, blue: 0.2)
    case "C": Color.orange; default: lane(1, s)
    }
  }
}

struct NeonBackground: View {
  var scanlines: Bool = true
  @Environment(\.colorScheme) private var scheme
  var body: some View {
    LinearGradient(colors: scheme == .dark
      ? [Color(red: 0.02, green: 0, blue: 0.06), Color(red: 0.04, green: 0.02, blue: 0.19), Color(red: 0.02, green: 0, blue: 0.06)]
      : [Color(red: 0.95, green: 0.96, blue: 1), Color(red: 0.9, green: 0.92, blue: 1)],
      startPoint: .top, endPoint: .bottom)
    .ignoresSafeArea()
    .overlay {
      if scanlines { Scanlines().ignoresSafeArea().allowsHitTesting(false) }
    }
  }
}

struct Scanlines: View {
  @Environment(\.colorScheme) private var scheme
  var body: some View {
    Canvas { ctx, size in
      var p = Path()
      var y: CGFloat = 0
      while y < size.height {
        p.addRect(CGRect(x: 0, y: y, width: size.width, height: 1))
        y += 3
      }
      ctx.fill(p, with: .color(.black.opacity(scheme == .dark ? 0.06 : 0.035)))
    }
  }
}

extension View {
  func neonCard(_ scheme: ColorScheme) -> some View {
    self.padding(14)
      .background(RoundedRectangle(cornerRadius: 16).fill(.ultraThinMaterial))
      .overlay(RoundedRectangle(cornerRadius: 16)
        .strokeBorder(LinearGradient(colors: [Neon.lane(0, scheme).opacity(0.7), Neon.lane(1, scheme).opacity(0.5)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1))
      .shadow(color: Neon.lane(0, scheme).opacity(0.18), radius: 12)
  }
}

struct GradeBadge: View {
  let grade: String
  @Environment(\.colorScheme) private var scheme
  var body: some View {
    Text(grade)
      .font(.system(size: 30, weight: .black, design: .monospaced))
      .foregroundStyle(Neon.grade(grade, scheme))
      .frame(width: 56, height: 56)
      .overlay(Circle().strokeBorder(Neon.grade(grade, scheme).opacity(0.8), lineWidth: 2))
      .shadow(color: Neon.grade(grade, scheme).opacity(0.6), radius: 8)
  }
}

struct LocalizedBanner: View {
  @Environment(LocalizationService.self) private var loc
  @Environment(\.colorScheme) private var scheme
  var body: some View {
    if let img = UIImage(named: "banner", in: loc.bundle, compatibleWith: nil) {
      Image(uiImage: img).resizable().scaledToFit()
        .clipShape(RoundedRectangle(cornerRadius: 16))
    } else {
      ZStack {
        RoundedRectangle(cornerRadius: 16)
          .fill(LinearGradient(colors: [Neon.lane(2, scheme).opacity(0.25), Neon.lane(0, scheme).opacity(0.12)],
                               startPoint: .topLeading, endPoint: .bottomTrailing))
        RoundedRectangle(cornerRadius: 16)
          .strokeBorder(LinearGradient(colors: [Neon.lane(0, scheme), Neon.lane(1, scheme)],
                                       startPoint: .leading, endPoint: .trailing), lineWidth: 1.5)
        HStack(spacing: 16) {
          Text("138")
            .font(.system(size: 58, weight: .black, design: .monospaced)).italic()
            .foregroundStyle(LinearGradient(colors: [Neon.lane(0, scheme), Neon.lane(1, scheme)],
                                            startPoint: .top, endPoint: .bottom))
            .shadow(color: Neon.lane(0, scheme).opacity(0.7), radius: 10)
          VStack(alignment: .leading, spacing: 4) {
            Text(loc.t("banner.subtitle"))
              .font(.system(.headline, design: .rounded).weight(.bold))
            Text("138 BPM • TRANCE TAPPER")
              .font(.system(.caption2, design: .monospaced))
              .foregroundStyle(.secondary)
          }
          Spacer()
        }
        .padding(.horizontal, 20)
      }
      .frame(height: 120)
    }
  }
}
