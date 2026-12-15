import AppKit
import SwiftUI

struct RouterPanelStyle {
  let scheme: ColorScheme
  let rowHeight: CGFloat = 36
  private var dark: Bool { scheme == .dark }

  var panel: Color { color(0xfcfcfd, 0x222429) }
  var ink: Color { color(0x1b2330, 0xf4f6fb) }
  var muted: Color { color(0x626b79, 0xadb6c4) }
  var accent: Color { color(0x0864cd, 0x7abeff) }
  var tint: Color { color(0xe7f1ff, 0x293d56) }
  var line: Color { ink.opacity(dark ? 0.13 : 0.11) }
  var success: Color { color(0x209c71, 0x50d4a4) }
  var silent: Color { color(0xb74c14, 0xffab72) }

  var wash: Color { color(0xe2f0ff, 0x23364e) }
  var glow: Color { color(0xafdaff, 0x144e79) }
  var disc: Color { color(0xffffff, 0x384d65) }
  var footer: Color { color(0xf5f6f8, 0x1e2025) }

  var track: NSColor { nsColor(0xdfe3e9, 0x474d56) }
  var masterTrack: NSColor { nsColor(0xc5d7e9, 0x46596d) }
  var masterFill: NSColor { nsColor(0x1676ec, 0x64afff) }
  var fill: NSColor { nsColor(0x5493eb, 0x689fe4) }
  var silentFill: NSColor { nsColor(0xa8b1be, 0x818a98) }

  private func color(_ light: UInt32, _ dark: UInt32) -> Color {
    Color(nsColor: nsColor(light, dark))
  }

  private func nsColor(_ light: UInt32, _ dark: UInt32) -> NSColor {
    let rgb = self.dark ? dark : light
    return NSColor(
      srgbRed: CGFloat((rgb >> 16) & 255) / 255,
      green: CGFloat((rgb >> 8) & 255) / 255,
      blue: CGFloat(rgb & 255) / 255,
      alpha: 1
    )
  }
}

struct RouterPanelButtonStyle: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    ButtonContent(configuration: configuration)
  }

  private struct ButtonContent: View {
    let configuration: ButtonStyle.Configuration
    @Environment(\.isEnabled) private var isEnabled
    @State private var hovering = false

    var body: some View {
      configuration.label
        .background(
          Color.primary.opacity(isEnabled && hovering ? 0.06 : 0),
          in: RoundedRectangle(cornerRadius: 9)
        )
        .opacity(!isEnabled ? 0.76 : configuration.isPressed ? 0.68 : 1)
        .onHover { hovering = $0 }
    }
  }
}
