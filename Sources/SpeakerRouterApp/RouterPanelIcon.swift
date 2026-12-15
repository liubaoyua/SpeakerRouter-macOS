import AppKit
import SwiftUI

// Outline artwork from Lucide 1.17.0. See ThirdParty/lucide/LICENSE.
enum RouterPanelIcon: CaseIterable {
  case audioLines
  case volume
  case refresh
  case reset
  case back
  case muted

  private static let images = Dictionary(
    uniqueKeysWithValues: allCases.compactMap { icon in
      guard let paths = icon.paths else { return nil as (Self, NSImage)? }
      let svg = """
        <svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"
          fill="none" stroke="black" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
          \(paths)
        </svg>
        """
      guard let image = NSImage(data: Data(svg.utf8)) else { return nil }
      image.isTemplate = true
      return (icon, image)
    })

  func view(size: CGFloat) -> some View {
    Group {
      if let image = Self.images[self] {
        Image(nsImage: image).renderingMode(.template).resizable().scaledToFit()
      } else {
        Image(systemName: fallback).resizable().scaledToFit()
      }
    }
    .frame(width: size, height: size)
    .accessibilityHidden(true)
  }

  private var paths: String? {
    switch self {
    case .audioLines:
      """
      <path d="M2 10v3" />
      <path d="M6 6v11" />
      <path d="M10 3v18" />
      <path d="M14 8v7" />
      <path d="M18 5v13" />
      <path d="M22 10v3" />
      """
    case .volume:
      """
      <path d="M11 4.702a.705.705 0 0 0-1.203-.498L6.413 7.587A1.4 1.4 0 0 1 5.416 8H3a1 1 0 0 0-1 1v6a1 1 0 0 0 1 1h2.416a1.4 1.4 0 0 1 .997.413l3.383 3.384A.705.705 0 0 0 11 19.298z" />
      <path d="M16 9a5 5 0 0 1 0 6" />
      <path d="M19.364 18.364a9 9 0 0 0 0-12.728" />
      """
    case .refresh:
      """
      <path d="M3 12a9 9 0 0 1 9-9 9.75 9.75 0 0 1 6.74 2.74L21 8" />
      <path d="M21 3v5h-5" />
      <path d="M21 12a9 9 0 0 1-9 9 9.75 9.75 0 0 1-6.74-2.74L3 16" />
      <path d="M8 16H3v5" />
      """
    case .reset:
      """
      <path d="M3 12a9 9 0 1 0 9-9 9.75 9.75 0 0 0-6.74 2.74L3 8" />
      <path d="M3 3v5h5" />
      """
    case .back:
      """
      <path d="m15 18-6-6 6-6" />
      """
    case .muted:
      nil
    }
  }

  private var fallback: String {
    switch self {
    case .audioLines: "waveform"
    case .volume: "speaker.wave.2"
    case .refresh: "arrow.clockwise"
    case .reset: "arrow.counterclockwise"
    case .back: "chevron.left"
    case .muted: "speaker.slash"
    }
  }
}
