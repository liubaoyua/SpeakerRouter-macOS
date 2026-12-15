import AppKit
import SwiftUI
import Testing

@testable import SpeakerRouterApp

@MainActor
@Suite("Sound ribbon")
struct SoundRibbonTests {
  @Test("Louder output increases motion and silence returns exactly to the original curves")
  func dynamics() {
    var motion = SoundRibbonMotion()
    motion.advance(peak: 0.00001)
    #expect(motion == SoundRibbonMotion())
    motion.advance(peak: 0.01)
    let quiet = motion
    motion.advance(peak: 0.9)
    #expect(quiet.level > 0)
    #expect(motion.level > quiet.level && motion.level <= 1)
    #expect(motion.phase > quiet.phase)
    let loud = motion
    motion.advance(peak: 0)
    #expect(motion.level > 0 && motion.level < loud.level)
    for _ in 0..<30 { motion.advance(peak: 0) }
    #expect(motion == SoundRibbonMotion())
  }

  @Test("Preloading does not start metering and hiding stops all reads until reopened")
  func visibility() async throws {
    let meter = TestMeter()
    let controller = SoundRibbonController(source: meter)
    controller.ribbonVisible = true
    #expect(meter.transitions.isEmpty)
    controller.panelVisible = true
    controller.panelVisible = true
    #expect(meter.transitions == [true])
    let deadline = ContinuousClock.now + .seconds(1)
    while meter.reads == 0 && ContinuousClock.now < deadline {
      try await Task.sleep(for: .milliseconds(10))
    }
    #expect(controller.motion.level > 0)
    controller.panelVisible = false
    let reads = meter.reads
    #expect(controller.motion == SoundRibbonMotion())
    try await Task.sleep(for: .milliseconds(100))
    #expect(meter.reads == reads)
    controller.panelVisible = true
    controller.ribbonVisible = false
    controller.panelVisible = false
    #expect(meter.transitions == [true, false, true, false])
  }

  @Test("The mounted ribbon stops when space is too narrow or settings replace it")
  func layoutLifecycle() async throws {
    _ = NSApplication.shared
    let meter = TestMeter()
    let controller = SoundRibbonController(source: meter)
    let layout = LayoutState()
    let panel = RouterPanelWindow(content: Content(layout: layout, controller: controller))
    defer { panel.close() }
    controller.panelVisible = true
    for width: CGFloat in [184, 80, 150, 0] {
      layout.width = width
      let deadline = ContinuousClock.now + .seconds(1)
      repeat {
        panel.contentView?.layoutSubtreeIfNeeded()
        try await Task.sleep(for: .milliseconds(10))
      } while controller.ribbonVisible != (width > 90) && ContinuousClock.now < deadline
      #expect(controller.ribbonVisible == (width > 90))
    }
    #expect(meter.transitions == [true, false, true, false])
  }

  private final class TestMeter: SoundRibbonSource {
    var transitions = [Bool]()
    var reads = 0
    func setOutputMeterEnabled(_ enabled: Bool) { transitions.append(enabled) }
    func takeOutputPeak() -> Float {
      reads += 1
      return 0.5
    }
  }

  private final class LayoutState: ObservableObject {
    @Published var width: CGFloat = 184
  }

  private struct Content: View {
    @ObservedObject var layout: LayoutState
    let controller: SoundRibbonController

    var body: some View {
      ZStack {
        if layout.width > 0 {
          SoundRibbon(style: RouterPanelStyle(scheme: .light), controller: controller)
            .frame(width: layout.width)
        }
      }
      .frame(width: 408, height: 100)
    }
  }
}
