import AppKit
import SpeakerRouterCore
import SwiftUI

struct RouterMenuView: View {
  @ObservedObject var model: RouterViewModel
  @State private var showingSettings = false
  @State private var confirmingDriverUninstall = false
  @Environment(\.colorScheme) private var scheme

  private let visibleDeviceCount = 5
  private var style: RouterPanelStyle { RouterPanelStyle(scheme: scheme) }
  private var panelShape: RoundedRectangle {
    RoundedRectangle(cornerRadius: 19, style: .continuous)
  }

  var body: some View {
    VStack(spacing: 0) {
      if showingSettings {
        settings
      } else {
        controls
      }
      if let error = model.lastError {
        Label(error, systemImage: "exclamationmark.triangle")
          .font(.caption)
          .foregroundStyle(.red)
          .textSelection(.enabled)
          .padding(.horizontal, 20)
          .padding(.bottom, 12)
      }
      footer
    }
    .frame(width: 408)
    .foregroundStyle(style.ink)
    .background(style.panel, in: panelShape)
    .clipShape(panelShape)
    .overlay {
      panelShape.strokeBorder(style.line)
        .allowsHitTesting(false)
    }
    .tint(style.accent)
  }

  private var rule: some View {
    Rectangle()
      .fill(style.line)
      .frame(height: 0.5)
      .accessibilityHidden(true)
  }

  private var controls: some View {
    VStack(spacing: 0) {
      currentOutput
      VStack(alignment: .leading, spacing: 8) {
        VStack(spacing: 3) {
          HStack(spacing: 8) {
            Text("输出设备")
              .font(.system(size: 12, weight: .semibold))
              .foregroundStyle(style.muted)
              .accessibilityAddTraits(.isHeader)
            Spacer()
            if model.manualLockedUID != nil {
              Button {
                model.useAutomaticRouting()
              } label: {
                Text("恢复自动选择")
                  .font(.system(size: 12, weight: .medium))
                  .foregroundStyle(style.accent)
                  .padding(.horizontal, 4)
                  .frame(height: 26)
                  .contentShape(Rectangle())
              }
              .buttonStyle(RouterPanelButtonStyle())
            }
            Button {
              model.refresh()
            } label: {
              RouterPanelIcon.refresh.view(size: 14)
                .frame(width: 26, height: 26)
                .contentShape(Rectangle())
            }
            .buttonStyle(RouterPanelButtonStyle())
            .foregroundStyle(style.muted)
            .accessibilityLabel("重新扫描设备")
            .help("重新扫描设备")
          }
          .padding(.leading, 8)
          if model.devices.count > visibleDeviceCount {
            ScrollView { deviceRows }
              .frame(height: style.rowHeight * CGFloat(visibleDeviceCount))
          } else if model.devices.isEmpty {
            Text("暂无设备")
              .font(.system(size: 12))
              .foregroundStyle(style.muted)
              .frame(maxWidth: .infinity, minHeight: 28, alignment: .leading)
              .padding(.horizontal, 8)
          } else {
            deviceRows
          }
        }
        rule.padding(.horizontal, 8)
        if model.activeRoute?.isDirect == true {
          Label("原生直通时无法调整应用音量", systemImage: "info.circle")
            .font(.system(size: 12))
            .foregroundStyle(style.muted)
            .padding(8)
        } else {
          AppVolumeSection(controller: model.appVolumes, style: style)
        }
      }
      .padding(.horizontal, 12)
      .padding(.top, 3)
      .padding(.bottom, 10)
    }
  }

  private var currentOutput: some View {
    let selected = model.devices.first { $0.id == model.selectedUID }
    let isRouting = selected.map { $0.id == model.activeOutputUID } ?? false

    return VStack(alignment: .leading, spacing: 12) {
      HStack(spacing: 12) {
        Image(systemName: selected.map(deviceSymbol) ?? "speaker.slash")
          .font(.system(size: 23, weight: .medium))
          .foregroundStyle(style.accent)
          .frame(width: 46, height: 46)
          .background(style.disc, in: Circle())
          .overlay { Circle().strokeBorder(.white.opacity(0.36), lineWidth: 0.75) }
          .shadow(color: style.accent.opacity(0.13), radius: 5, y: 2)
          .accessibilityHidden(true)
        VStack(alignment: .leading, spacing: 3) {
          HStack(spacing: 5) {
            if isRouting, let route = model.activeRoute {
              Text(route.isDirect ? "原生直通" : "中转")
                .foregroundStyle(style.accent)
              Text("·").accessibilityHidden(true)
              Text(route.rateLabel)
            } else {
              Text("音频输出")
            }
            Text("·").accessibilityHidden(true)
            Text(model.manualLockedUID == nil ? "自动路由" : "手动锁定")
          }
          .font(.system(size: 11.5, weight: .medium))
          .foregroundStyle(style.muted)
          Text(selected?.displayName ?? "未选择设备")
            .font(.system(size: 21, weight: .semibold))
            .lineLimit(2)
            .fixedSize(horizontal: false, vertical: true)
        }
        .layoutPriority(1)
        Spacer(minLength: 0)
          .frame(height: 46)
          .background(alignment: .trailing) {
            if isRouting, model.activeRoute?.isDirect == false {
              SoundRibbon(style: style, controller: model.soundRibbon)
                .allowsHitTesting(false)
                .frame(maxWidth: 184)
                .padding(.trailing, -20)
            }
          }
      }
      if let selected {
        deviceVolume(selected, isMaster: true)
      }
      if !isRouting {
        Text(model.routeStatus)
          .font(.system(size: 12))
          .foregroundStyle(style.muted)
      }
    }
    .padding(.horizontal, 20)
    .padding(.top, 19)
    .padding(.bottom, 12)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(alignment: .topTrailing) {
      ZStack(alignment: .topTrailing) {
        LinearGradient(colors: [style.wash, style.panel], startPoint: .top, endPoint: .bottom)
        RadialGradient(
          colors: [style.glow.opacity(0.7), .clear], center: .topTrailing,
          startRadius: 0, endRadius: 166
        )
        .mask(
          LinearGradient(
            colors: [.black, .black.opacity(0.6), .clear],
            startPoint: .top, endPoint: .bottom))
      }
      .allowsHitTesting(false)
    }
    .help(model.routeStatus)
  }

  private var deviceRows: some View {
    VStack(spacing: 0) {
      ForEach(model.devices) { row in
        let selected = model.selectedUID == row.id
        let locked = model.manualLockedUID == row.id
        let detail = row.isOnline ? deviceType(row) : "离线"
        Button {
          model.select(row.id)
        } label: {
          HStack(spacing: 9) {
            Image(systemName: deviceSymbol(row))
              .font(.system(size: 15, weight: .medium))
              .foregroundStyle(selected ? style.accent : style.muted)
              .frame(width: 24)
            Text(row.displayName)
              .font(.system(size: 13, weight: selected ? .semibold : .medium))
              .foregroundStyle(row.isOnline ? style.ink : style.muted)
              .lineLimit(1)
            Spacer(minLength: 4)
            Text(detail)
              .font(.system(size: 11.5))
              .foregroundStyle(style.muted)
            if selected {
              Image(systemName: locked ? "lock.fill" : "checkmark")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(style.accent)
                .frame(width: 15)
            } else {
              Color.clear.frame(width: 15, height: 1)
                .accessibilityHidden(true)
            }
          }
          .padding(.leading, 7)
          .padding(.trailing, 10)
          .frame(height: style.rowHeight)
          .background(selected ? style.tint : .clear, in: RoundedRectangle(cornerRadius: 10))
          .contentShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(RouterPanelButtonStyle())
        .disabled(!row.isOnline)
        .accessibilityLabel(row.displayName)
        .accessibilityValue(selected ? (locked ? "手动锁定" : "已选择") : detail)
        .help(row.isOnline ? "手动锁定 \(row.displayName)" : row.displayName)
      }
    }
  }

  private var footer: some View {
    VStack(spacing: 0) {
      rule
      HStack(spacing: 6) {
        RouterPanelIcon.audioLines.view(size: 16)
          .foregroundStyle(style.accent)
        Text("SpeakerRouter")
          .font(.system(size: 12, weight: .semibold))
        Spacer(minLength: 4)
        if showingSettings {
          Button {
            NSApplication.shared.terminate(nil)
          } label: {
            Label("退出", systemImage: "power")
              .padding(.horizontal, 5)
              .frame(height: 28)
              .contentShape(Rectangle())
          }
        } else {
          if model.driverState.isChanging {
            ProgressView().controlSize(.mini)
          } else {
            Circle()
              .fill(model.driverState.isCompatibleForRouting ? style.success : style.muted)
              .frame(width: 6, height: 6)
              .accessibilityHidden(true)
          }
          Text(
            model.driverState.isCompatibleForRouting
              ? "驱动已安装" : "驱动 · \(model.driverState.description)"
          )
          .font(.system(size: 11))
          .lineLimit(2)
          .fixedSize(horizontal: false, vertical: true)
          .help(model.driverState.description)
          Button {
            showingSettings = true
          } label: {
            Image(systemName: "gearshape")
              .font(.system(size: 15, weight: .medium))
              .frame(width: 28, height: 28)
              .contentShape(Rectangle())
          }
          .accessibilityLabel("设置")
          .help("设置")
        }
      }
      .foregroundStyle(style.muted)
      .buttonStyle(RouterPanelButtonStyle())
      .padding(.leading, 20)
      .padding(.trailing, 12)
      .padding(.vertical, 7)
    }
    .background { Rectangle().fill(style.footer) }
  }

  private var settings: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack(spacing: 6) {
        Button {
          showingSettings = false
          confirmingDriverUninstall = false
        } label: {
          RouterPanelIcon.back.view(size: 19)
            .frame(width: 30, height: 30)
            .contentShape(Rectangle())
        }
        .buttonStyle(RouterPanelButtonStyle())
        .accessibilityLabel("返回")
        .help("返回")
        Text("设置")
          .font(.system(size: 17, weight: .semibold))
        Spacer()
      }
      .padding(.horizontal, 12)
      .padding(.top, 13)
      .padding(.bottom, 2.5)
      .background {
        LinearGradient(colors: [style.wash, style.panel], startPoint: .top, endPoint: .bottom)
      }

      VStack(alignment: .leading, spacing: 13) {
        HStack {
          Text("登录时自动启动")
            .accessibilityHidden(true)
          Spacer()
          Toggle(
            "登录时自动启动",
            isOn: Binding(
              get: { model.launchAtLoginEnabled },
              set: { model.setLaunchAtLogin($0) }
            )
          )
          .toggleStyle(.switch)
          .labelsHidden()
          .controlSize(.small)
        }

        VStack(alignment: .leading, spacing: 4) {
          Toggle(isOn: Binding(
            get: { model.preferDirect },
            set: { model.setPreferDirect($0) }
          )) {
            Text("优先使用原生直通").frame(maxWidth: .infinity, alignment: .leading)
          }
          .toggleStyle(.switch)
          .controlSize(.small)
          .disabled(model.driverState.isChanging)
          Text("支持系统调音的设备优先直通，其余设备使用中转。仅中转时可调整应用音量。")
            .font(.system(size: 11.5))
            .foregroundStyle(style.muted)
            .fixedSize(horizontal: false, vertical: true)
        }

        rule
        VStack(alignment: .leading, spacing: 8) {
          Text("设备顺序与音量")
            .font(.system(size: 13, weight: .medium))
            .accessibilityAddTraits(.isHeader)
          if model.devices.isEmpty {
            Text("暂无设备")
              .foregroundStyle(style.muted)
          } else {
            Text("自动路由优先使用排在最前的在线设备")
              .font(.system(size: 11.5))
              .foregroundStyle(style.muted)
            if model.devices.count > 4 {
              ScrollView { devicePreferences }
                .frame(height: 220)
            } else {
              devicePreferences
            }
          }
        }
        rule
        driverSettings
      }
      .padding(.horizontal, 20)
      .padding(.bottom, 16)
    }
  }

  private var devicePreferences: some View {
    VStack(spacing: 10) {
      ForEach(Array(model.devices.enumerated()), id: \.element.id) { index, row in
        VStack(spacing: 2) {
          HStack {
            Image(systemName: deviceSymbol(row))
              .foregroundStyle(style.muted)
              .frame(width: 18)
            Text(row.displayName)
              .font(.system(size: 12.5, weight: .medium))
              .lineLimit(1)
              .help(row.displayName)
            if !row.isOnline {
              Text("离线")
                .font(.caption)
                .foregroundStyle(style.muted)
            }
            Spacer()
            moveButton(row, offset: -1, disabled: index == 0)
            moveButton(row, offset: 1, disabled: index == model.devices.count - 1)
          }
          deviceVolume(row)
        }
      }
    }
  }

  private func moveButton(_ row: RoutableOutputDevice, offset: Int, disabled: Bool) -> some View {
    let action = offset < 0 ? "上移" : "下移"
    return Button {
      model.move(row.id, offset: offset)
    } label: {
      Image(systemName: offset < 0 ? "chevron.up" : "chevron.down")
        .font(.system(size: 11, weight: .semibold))
        .frame(width: 24, height: 22)
        .contentShape(Rectangle())
    }
    .buttonStyle(RouterPanelButtonStyle())
    .disabled(disabled)
    .accessibilityLabel("\(action) \(row.displayName)")
    .help("\(action) \(row.displayName)")
  }

  private var driverSettings: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack {
        Text("音频驱动")
          .font(.system(size: 13, weight: .medium))
        Spacer()
        Text(model.driverState.description)
          .font(.caption)
          .foregroundStyle(style.muted)
      }

      if model.driverState.primaryActionTitle != nil || model.driverState.canUninstall {
        HStack {
          if let title = model.driverState.primaryActionTitle {
            Button(title) { model.installOrUpdateDriver() }
          }
          if model.driverState.canUninstall {
            if confirmingDriverUninstall {
              Text("确认卸载？")
                .font(.caption)
                .foregroundStyle(style.muted)
              Button("确认", role: .destructive) {
                confirmingDriverUninstall = false
                model.uninstallDriver()
              }
              Button("取消") { confirmingDriverUninstall = false }
            } else {
              Button("卸载驱动", role: .destructive) { confirmingDriverUninstall = true }
            }
          }
        }
        .controlSize(.small)
      }
    }
  }

  private func deviceVolume(_ row: RoutableOutputDevice, isMaster: Bool = false) -> some View {
    let volume = (row.id == model.activeOutputUID ? model.directVolume : nil) ?? row.preference.volume
    let percent = Int((volume * 100).rounded())
    return HStack(spacing: 7) {
      RouterPanelIcon.volume.view(size: isMaster ? 18 : 15)
        .foregroundStyle(style.muted)
      RouterVolumeSlider(
        value: Binding(
          get: { volume },
          set: { model.setVolume($0, for: row.id) }
        ),
        kind: isMaster ? .master : .device,
        label: "\(row.displayName) 音量",
        percent: percent,
        style: style
      )
      .frame(height: isMaster ? 22 : 20)
      Text("\(percent)%")
        .font(.system(size: isMaster ? 14 : 12, weight: .semibold).monospacedDigit())
        .frame(width: isMaster ? 43 : 39, alignment: .trailing)
        .accessibilityHidden(true)
    }
  }

  private func deviceSymbol(_ row: RoutableOutputDevice) -> String {
    switch row.preference.kind {
    case .headphones:
      if row.displayName.localizedCaseInsensitiveContains("AirPods Pro") { return "airpodspro" }
      if row.displayName.localizedCaseInsensitiveContains("AirPods Max") { return "airpodsmax" }
      if row.displayName.localizedCaseInsensitiveContains("AirPods") { return "airpods" }
      return "headphones"
    case .display: return "display"
    case .builtInSpeaker: return "laptopcomputer"
    case .other: return "hifispeaker"
    }
  }

  private func deviceType(_ row: RoutableOutputDevice) -> String {
    switch row.preference.transport {
    case .bluetooth, .bluetoothLE: "蓝牙"
    case .builtIn: "内建"
    case .usb: "USB"
    case .hdmi: "HDMI"
    case .displayPort: "DisplayPort"
    case .airPlay: "AirPlay"
    default:
      switch row.preference.kind {
      case .headphones: "耳机"
      case .display: "显示器"
      case .builtInSpeaker: "内建"
      case .other: "其他"
      }
    }
  }
}
