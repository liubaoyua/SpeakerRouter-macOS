import AppKit
import SwiftUI
import Testing

@testable import SpeakerRouterApp

@MainActor
@Suite("Menu bar panel")
struct RouterPanelTests {
  @Test("The window follows content changes without moving its top edge")
  func dynamicHeight() async throws {
    _ = NSApplication.shared
    let model = PanelModel()
    let panel = RouterPanelWindow(content: PanelContent(model: model))
    defer { panel.close() }
    let container = try #require(panel.contentView)
    let top = panel.frame.maxY

    for height: CGFloat in [455, 381, 584, 455] {
      model.height = height
      // The hosting view lays out before the panel applies its new size.
      let deadline = ContinuousClock.now + .seconds(1)
      repeat {
        container.layoutSubtreeIfNeeded()
        try await Task.sleep(for: .milliseconds(5))
      } while panel.frame.height != height && ContinuousClock.now < deadline
      #expect(panel.frame.size == NSSize(width: 408, height: height))
      #expect(panel.frame.maxY == top)
      #expect(container.bounds.size == panel.frame.size)
      #expect(container.subviews.first?.frame == container.bounds)
    }
  }

  @Test("Device and muted application sliders keep their own ranges and send changes")
  func volumeControls() throws {
    _ = NSApplication.shared
    for kind: RouterVolumeSlider.Kind in [.master, .device, .application] {
      let isApp = kind == .application
      var value = isApp ? 75.0 : 0.75
      let slider = RouterVolumeSlider(
        value: Binding(get: { value }, set: { value = $0 }),
        kind: kind,
        label: "音量",
        percent: 75,
        style: RouterPanelStyle(scheme: .dark),
        isMuted: isApp
      )
      let panel = RouterPanelWindow(content: slider.frame(width: 408, height: 22))
      defer { panel.close() }
      let content = try #require(panel.contentView)
      content.layoutSubtreeIfNeeded()
      let control = try #require(findSlider(in: content))
      #expect(control.minValue == 0)
      #expect(control.maxValue == (isApp ? 200 : 1))
      #expect(control.doubleValue == value)
      #expect(control.isContinuous)
      #expect(control.accessibilityValueDescription() == (isApp ? "已静音，75%" : "75%"))
      control.doubleValue = isApp ? 150 : 0.25
      #expect(control.sendAction(control.action, to: control.target))
      #expect(value == (isApp ? 150 : 0.25))
    }
  }

  private func findSlider(in view: NSView) -> NSSlider? {
    if let slider = view as? NSSlider { return slider }
    for subview in view.subviews {
      if let slider = findSlider(in: subview) { return slider }
    }
    return nil
  }

  private final class PanelModel: ObservableObject {
    @Published var height: CGFloat = 455
  }

  private struct PanelContent: View {
    @ObservedObject var model: PanelModel

    var body: some View {
      Color.clear.frame(width: 408, height: model.height)
    }
  }
}
