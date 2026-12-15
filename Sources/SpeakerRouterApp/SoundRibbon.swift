import SpeakerRouterCore
import SwiftUI

@MainActor
protocol SoundRibbonSource: AnyObject {
  func setOutputMeterEnabled(_ enabled: Bool)
  func takeOutputPeak() -> Float
}

extension AudioRelayEngine: SoundRibbonSource {}

struct SoundRibbonMotion: Equatable {
  private(set) var level: Double = 0
  private(set) var phase: Double = 0

  mutating func advance(peak: Float) {
    // Lift quiet passages, respond quickly to transients and ease back to the idle curves.
    let target = peak > 0.0002 ? min(1, 1.3 * cbrt(Double(peak))) : 0
    level += (target - level) * (target > level ? 0.65 : 0.21)
    if level < 0.005 {
      self = Self()
      return
    }
    phase = (phase + 0.085 + level * 0.16).truncatingRemainder(dividingBy: 2 * .pi)
  }
}

@MainActor
final class SoundRibbonController: ObservableObject {
  @Published private(set) var motion = SoundRibbonMotion()

  // AppKit retains the hosting view while the panel is ordered out. SwiftUI
  // separately removes the ribbon in settings or when the device name is long.
  var panelVisible = false { didSet { updateMonitoring() } }
  var ribbonVisible = false { didSet { updateMonitoring() } }
  private let source: SoundRibbonSource?
  private var sampling: Task<Void, Never>?

  init(source: SoundRibbonSource?) {
    self.source = source
  }

  private func updateMonitoring() {
    let active = panelVisible && ribbonVisible
    guard let source, active != (sampling != nil) else { return }
    source.setOutputMeterEnabled(active)
    if !active {
      sampling?.cancel()
      sampling = nil
      if motion.level > 0 { motion = SoundRibbonMotion() }
      return
    }

    sampling = Task { [weak self] in
      while !Task.isCancelled {
        do {
          try await Task.sleep(for: .milliseconds(33))
        } catch {
          return
        }
        guard let self, !Task.isCancelled else { return }
        var next = self.motion
        next.advance(peak: source.takeOutputPeak())
        if next != self.motion { self.motion = next }
      }
    }
  }

  isolated deinit {
    sampling?.cancel()
    if sampling != nil { source?.setOutputMeterEnabled(false) }
  }
}

struct SoundRibbon: View {
  let style: RouterPanelStyle
  @ObservedObject var controller: SoundRibbonController
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    let motion = controller.motion
    let level = motion.level
    let amplitude = reduceMotion ? 0 : level * 0.9
    let phase = motion.phase
    GeometryReader { bounds in
      if bounds.size.width > 90 {
        Canvas { context, size in
          let w = size.width
          let stroke = GraphicsContext.Shading.linearGradient(
            Gradient(colors: [
              style.accent.opacity(0), style.accent.opacity(0.26 + level * 0.21),
              style.accent.opacity(0.14 + level * 0.13),
            ]),
            startPoint: .zero, endPoint: CGPoint(x: w, y: 0)
          )
          let crossing = 0.52 + amplitude * 0.09 * sin(phase)
          for index in 0...17 {
            let t = Double(index) / 17
            let wave = phase + 1.5 * t
            let y = 37 + 11 * sin(4.0 * t) + amplitude * (14 * sin(wave) - 4)
            let offset = 17 - 45 * t + 14 * amplitude * cos(wave)
            var line = Path()
            line.move(to: CGPoint(x: 0, y: 38))
            line.addCurve(
              to: CGPoint(x: w * crossing, y: y),
              control1: CGPoint(x: w * 0.24, y: 3 + t * 40 + amplitude * 16 * cos(wave)),
              control2: CGPoint(x: w * (crossing - 0.17), y: y - offset))
            line.addCurve(
              to: CGPoint(x: w, y: 12 + 35 * t + amplitude * 10 * sin(wave - 1)),
              control1: CGPoint(x: w * (crossing + 0.17), y: y + offset),
              control2: CGPoint(x: w * 0.81, y: 5 - 8 * t + amplitude * (9 - 20 * sin(wave))))
            context.stroke(line, with: stroke, lineWidth: 0.7)
          }
        }
        .onAppear { controller.ribbonVisible = true }
        .onDisappear { controller.ribbonVisible = false }
      }
    }
    .frame(height: 64)
    .accessibilityHidden(true)
  }
}
