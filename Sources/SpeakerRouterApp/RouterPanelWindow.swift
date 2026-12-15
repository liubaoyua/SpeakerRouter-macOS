import AppKit
import SwiftUI

// Own the complete window surface so no system menu material or insets surround
// the panel. Let SwiftUI report its natural height independently of the current frame.
@MainActor
final class RouterPanelWindow: NSPanel {
  private let hostingController: NSHostingController<AnyView>
  var anchor: (() -> (button: NSRect, screen: NSRect)?)?

  init<Content: View>(content: Content) {
    hostingController = NSHostingController(rootView: AnyView(EmptyView()))
    super.init(
      contentRect: .zero,
      styleMask: [.borderless, .nonactivatingPanel],
      backing: .buffered,
      defer: false
    )
    title = "SpeakerRouter"
    isReleasedWhenClosed = false
    isOpaque = false
    backgroundColor = .clear
    hasShadow = true
    hidesOnDeactivate = false
    level = .popUpMenu
    collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
    animationBehavior = .none
    hostingController.safeAreaRegions = []
    hostingController.sizingOptions = []
    hostingController.rootView = AnyView(
      content
        .fixedSize(horizontal: false, vertical: true)
        .onGeometryChange(for: CGSize.self) {
          $0.size
        } action: { [weak self] size in
          // Avoid changing the AppKit frame during the SwiftUI layout pass.
          Task { @MainActor [weak self] in
            self?.fitContent(size)
          }
        }
    )

    let container = NSView()
    let hostingView = hostingController.view
    hostingView.autoresizingMask = [.width, .height]
    container.addSubview(hostingView)
    contentView = container

    fitContent(hostingController.sizeThatFits(in: NSSize(width: 408, height: 10_000)))
  }

  override var canBecomeKey: Bool { true }
  override var canBecomeMain: Bool { false }

  func show() {
    fitContent(hostingController.sizeThatFits(in: NSSize(width: 408, height: 10_000)))
    makeKeyAndOrderFront(nil)
  }

  private func fitContent(_ size: NSSize) {
    guard size.width.isFinite, size.height.isFinite, size.width > 0, size.height > 0 else {
      return
    }
    let size = NSSize(width: ceil(size.width), height: ceil(size.height))
    var frame = NSRect(
      origin: NSPoint(x: self.frame.minX, y: self.frame.maxY - size.height), size: size)
    if let (button, screen) = anchor?() {
      frame.origin.x = min(
        max(button.midX - size.width / 2, screen.minX + 6), screen.maxX - size.width - 6)
      frame.origin.y = max(screen.minY + 6, button.minY - 6 - size.height)
    }
    guard frame != self.frame else { return }
    setFrame(frame, display: isVisible)
    hostingController.view.frame = contentView?.bounds ?? .zero
    invalidateShadow()
  }

  override func cancelOperation(_ sender: Any?) {
    orderOut(nil)
  }
}
