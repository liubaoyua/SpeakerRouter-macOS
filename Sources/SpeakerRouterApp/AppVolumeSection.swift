import AppKit
import SwiftUI

struct AppVolumeSection: View {
  @ObservedObject var controller: AppVolumeController
  let style: RouterPanelStyle

  private let visibleAppCount = 4

  var body: some View {
    VStack(alignment: .leading, spacing: 3) {
      Text("应用音量")
        .font(.system(size: 12, weight: .semibold))
        .foregroundStyle(style.muted)
        .padding(.leading, 8)
        .frame(height: 24)
        .accessibilityAddTraits(.isHeader)

      if controller.isUnavailable {
        emptyMessage("暂时无法读取或调整应用音量")
      }
      if controller.rows.isEmpty {
        if !controller.isUnavailable {
          emptyMessage("暂无应用通过 SpeakerRouter 播放")
        }
      } else if controller.rows.count > visibleAppCount {
        ScrollView { rows }
          .frame(height: style.rowHeight * CGFloat(visibleAppCount))
      } else {
        rows
      }
    }
    .onAppear { controller.refresh() }
  }

  private var rows: some View {
    VStack(spacing: 0) {
      ForEach(controller.rows) { row in
        AppVolumeControls(row: row, controller: controller, style: style)
      }
    }
    .disabled(controller.isUnavailable)
  }

  private func emptyMessage(_ message: String) -> some View {
    HStack(spacing: 9) {
      RouterPanelIcon.audioLines.view(size: 16)
      Text(message)
    }
    .font(.system(size: 12))
    .foregroundStyle(style.muted)
    .frame(maxWidth: .infinity, minHeight: 34, alignment: .leading)
    .padding(.horizontal, 9)
  }
}

private struct AppVolumeControls: View {
  let row: AppVolumeRow
  let controller: AppVolumeController
  let style: RouterPanelStyle
  @State private var appIcon: NSImage?

  var body: some View {
    HStack(spacing: 5) {
      HStack(spacing: 8) {
        appTile
        Text(row.name)
          .font(.system(size: 13, weight: .medium))
          .lineLimit(1)
          .help(row.name)
      }
      .frame(width: 105, alignment: .leading)

      RouterVolumeSlider(
        value: Binding(
          get: { Double(row.percent) },
          set: { controller.setPercent(Int($0.rounded()), for: row.id) }
        ),
        kind: .application,
        label: "\(row.name) 音量",
        percent: row.percent,
        style: style,
        isMuted: row.isMuted
      )
      .frame(height: 20)

      Text("\(row.percent)%")
        .font(.system(size: 12, weight: .medium).monospacedDigit())
        .foregroundStyle(row.isMuted ? style.muted : style.ink)
        .frame(width: 39, alignment: .trailing)
        .accessibilityHidden(true)

      HStack(spacing: 1) {
        Button {
          controller.toggleMute(for: row.id)
        } label: {
          (row.isMuted ? RouterPanelIcon.muted : .volume)
            .view(size: 15)
            .frame(width: 26, height: 26)
            .background(row.isMuted ? style.silent.opacity(0.12) : .clear, in: Circle())
            .contentShape(Rectangle())
        }
        .foregroundStyle(row.isMuted ? style.silent : style.muted)
        .help(row.isMuted ? "取消静音" : "静音")
        .accessibilityLabel("\(row.name) \(row.isMuted ? "取消静音" : "静音")")

        Button {
          controller.reset(row.id)
        } label: {
          RouterPanelIcon.reset.view(size: 14)
            .frame(width: 26, height: 26)
            .contentShape(Rectangle())
        }
        .foregroundStyle(style.muted)
        .help("恢复默认音量（100%）")
        .accessibilityLabel("\(row.name) 恢复默认音量")
        .disabled(row.percent == 100 && !row.isMuted)
      }
      .buttonStyle(RouterPanelButtonStyle())
    }
    .padding(.leading, 6)
    .frame(height: style.rowHeight)
  }

  private var appTile: some View {
    Group {
      if let appIcon {
        Image(nsImage: appIcon).resizable().scaledToFit()
      } else {
        RouterPanelIcon.audioLines.view(size: 15)
          .foregroundStyle(style.muted)
          .frame(width: 22, height: 22)
          .background(style.line, in: RoundedRectangle(cornerRadius: 6))
      }
    }
    .frame(width: 26, height: 26)
    .accessibilityHidden(true)
    .onAppear {
      guard appIcon == nil, case .bundle(let id) = row.id,
        let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id)
      else { return }
      appIcon = NSWorkspace.shared.icon(forFile: url.path)
    }
  }
}
