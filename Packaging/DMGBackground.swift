// Render the Finder background at 1x and 2x. The app and Applications
// icons are real Finder items, positioned by dmg-settings.py.
import AppKit

let directory = URL(fileURLWithPath: CommandLine.arguments[1])
let size = NSSize(width: 660, height: 400)
let blue = NSColor(srgbRed: 0.03, green: 0.43, blue: 0.95, alpha: 1)
let ink = NSColor(srgbRed: 0.06, green: 0.1, blue: 0.17, alpha: 1)

func label(_ text: String, centerY: CGFloat, font: NSFont, color: NSColor) {
  let line = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: color])
  let bounds = line.size()
  line.draw(at: NSPoint(x: (size.width - bounds.width) / 2, y: centerY - bounds.height / 2))
}

for scale in [1, 2] {
  let bitmap = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: 660 * scale, pixelsHigh: 400 * scale,
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  bitmap.size = size
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
  let sky = NSColor(srgbRed: 0.84, green: 0.92, blue: 1, alpha: 1)
  NSGradient(starting: sky, ending: .white)!.draw(in: NSRect(origin: .zero, size: size), angle: 78)

  blue.withAlphaComponent(0.19).setStroke()
  for i in 0...39 {
    let t = CGFloat(i) / 39
    let path = NSBezierPath()
    path.move(to: NSPoint(x: -10, y: 28 + 65 * t))
    path.curve(to: NSPoint(x: 350, y: 46 - 26 * t),
               controlPoint1: NSPoint(x: 140, y: 156 - 184 * t),
               controlPoint2: NSPoint(x: 200, y: -38 + 132 * t))
    path.curve(to: NSPoint(x: 675, y: 68 + 54 * t),
               controlPoint1: NSPoint(x: 500, y: 130 - 184 * t),
               controlPoint2: NSPoint(x: 553, y: -65 + 220 * t))
    path.lineWidth = 0.65
    path.stroke()
  }

  label("安装 SpeakerRouter", centerY: 342, font: .systemFont(ofSize: 27, weight: .bold), color: ink)
  label("将左侧图标拖到右侧的「应用程序」文件夹", centerY: 301,
        font: .systemFont(ofSize: 15, weight: .medium), color: ink.withAlphaComponent(0.74))

  let arrow = NSBezierPath()
  arrow.move(to: NSPoint(x: 277, y: 192))
  arrow.line(to: NSPoint(x: 383, y: 192))
  arrow.move(to: NSPoint(x: 364, y: 211))
  arrow.line(to: NSPoint(x: 383, y: 192))
  arrow.line(to: NSPoint(x: 364, y: 173))
  blue.setStroke()
  arrow.lineCapStyle = .round
  arrow.lineJoinStyle = .round
  arrow.lineWidth = 6
  arrow.stroke()
  NSGraphicsContext.restoreGraphicsState()

  let filename = scale == 1 ? "install.png" : "install@2x.png"
  try bitmap.representation(using: .png, properties: [:])!.write(to: directory.appendingPathComponent(filename))
}
