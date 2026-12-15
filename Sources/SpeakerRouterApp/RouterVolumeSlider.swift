import AppKit
import SwiftUI

// An NSSlider keeps mouse, keyboard, and accessibility handling while its cell
// draws the track and thumb to match the rest of the panel.
struct RouterVolumeSlider: NSViewRepresentable {
  enum Kind {
    case master, device, application

    var maximum: Double { self == .application ? 200 : 1 }
  }

  @Binding var value: Double
  let kind: Kind
  let label: String
  let percent: Int
  let style: RouterPanelStyle
  var isMuted = false

  @Environment(\.isEnabled) private var isEnabled

  func makeCoordinator() -> Coordinator {
    Coordinator(value: $value)
  }

  func makeNSView(context: Context) -> NSSlider {
    let slider = NSSlider()
    let cell = VolumeCell()
    cell.controlSize = .small
    slider.cell = cell
    slider.minValue = 0
    slider.isContinuous = true
    slider.target = context.coordinator
    slider.action = #selector(Coordinator.change(_:))
    return slider
  }

  func updateNSView(_ slider: NSSlider, context: Context) {
    context.coordinator.value = $value
    slider.maxValue = kind.maximum
    slider.doubleValue = value
    slider.isEnabled = isEnabled
    slider.setAccessibilityLabel(label)
    slider.setAccessibilityValueDescription(isMuted ? "已静音，\(percent)%" : "\(percent)%")
    if let cell = slider.cell as? VolumeCell {
      cell.kind = kind
      cell.fill = isMuted ? style.silentFill : (kind == .master ? style.masterFill : style.fill)
      cell.track = kind == .master ? style.masterTrack : style.track
    }
    slider.needsDisplay = true
  }

  @MainActor
  final class Coordinator: NSObject {
    var value: Binding<Double>

    init(value: Binding<Double>) {
      self.value = value
    }

    @objc func change(_ slider: NSSlider) {
      value.wrappedValue = slider.doubleValue
    }
  }

  private final class VolumeCell: NSSliderCell {
    var fill = NSColor.controlAccentColor
    var track = NSColor.separatorColor
    var kind: Kind = .device

    private func geometry(flipped: Bool) -> (bar: NSRect, thumbCenter: NSPoint) {
      let flipped = controlView?.isFlipped ?? flipped
      let nativeBar = barRect(flipped: flipped)
      let nativeKnob = knobRect(flipped: flipped)
      // The thumb's center travels between its half-width insets. Draw the
      // visible rail over that same range and use its centerline for both parts.
      let inset = min(nativeKnob.width / 2, nativeBar.width / 2)
      let thickness: CGFloat = kind == .master ? 7 : 4.5
      let bar = NSRect(
        x: nativeBar.minX + inset,
        y: nativeBar.midY - thickness / 2,
        width: nativeBar.width - 2 * inset,
        height: thickness
      )
      let thumbCenter = NSPoint(
        x: min(max(nativeKnob.midX, bar.minX), bar.maxX),
        y: bar.midY
      )
      return (bar, thumbCenter)
    }

    override func drawBar(inside rect: NSRect, flipped: Bool) {
      let (bar, thumbCenter) = geometry(flipped: flipped)
      let shape = NSBezierPath(roundedRect: bar, xRadius: bar.height / 2, yRadius: bar.height / 2)
      (isEnabled ? track : track.withAlphaComponent(0.65)).setFill()
      shape.fill()

      guard bar.width > 0 else { return }
      NSGraphicsContext.saveGraphicsState()
      shape.addClip()
      (isEnabled ? fill : fill.withAlphaComponent(0.40)).setFill()
      NSBezierPath(
        rect: NSRect(
          x: bar.minX, y: bar.minY, width: thumbCenter.x - bar.minX, height: bar.height
        )
      )
      .fill()

      // App volume has unity gain at the midpoint of its 0–200% range.
      if kind == .application {
        let mark = NSRect(x: bar.midX - 0.75, y: bar.minY, width: 1.5, height: bar.height)
        (thumbCenter.x > bar.midX
          ? NSColor.white.withAlphaComponent(0.85)
          : NSColor.black.withAlphaComponent(0.25)).setFill()
        NSBezierPath(rect: mark).fill()
      }
      NSGraphicsContext.restoreGraphicsState()
    }

    override func drawKnob(_ rect: NSRect) {
      let center = geometry(flipped: false).thumbCenter
      let radius: CGFloat = kind == .master ? 7.5 : 6
      let knob = NSRect(
        x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2
      )
      NSGraphicsContext.saveGraphicsState()
      let shadow = NSShadow()
      shadow.shadowBlurRadius = 3
      shadow.shadowOffset = NSSize(width: 0, height: -1)
      shadow.shadowColor = NSColor.black.withAlphaComponent(0.24)
      shadow.set()
      NSColor.white.setFill()
      NSBezierPath(ovalIn: knob).fill()
      NSGraphicsContext.restoreGraphicsState()
      NSColor.black.withAlphaComponent(0.12).setStroke()
      let path = NSBezierPath(ovalIn: knob)
      path.lineWidth = 0.5
      path.stroke()
    }
  }
}
