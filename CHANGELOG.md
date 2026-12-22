# Changelog

All notable changes are documented in this file.

## Unreleased

## 0.8.0 - 2026-12-22

- 新增「优先使用原生直通」，默认关闭。开启后，支持系统调音的设备直接播放，无法调音的 HDMI 显示器等设备继续中转。
- 主面板显示实际路径和物理设备的标称采样率。直通时保留设备音量，暂停应用独立调音、放大、静音和声波显示。切回中转后恢复已保存的应用设置。
- 中转按设备匹配 44.1 或 48 kHz。其他或未知采样率请求 48 kHz，格式转换依赖系统 AUHAL。

## 0.7.0 - 2026-12-20

- Publish the first ad-hoc signed universal DMG and a Chinese installation guide.
- Fix an empty settings window on login and animate the sound ribbon with
  output peaks while the menu is visible.

- Redesign the menu bar panel around the current output and master volume.
  The panel follows the system appearance, shows app icons, and marks
  muted apps and the 100% gain position.

- Expose SpeakerRouter as an output-only device in macOS Sound settings.
  Requires a driver update.

- Add per-app volume, mute, and reset in the menu. Apply 0–200% gain before mixing,
  remember settings by application bundle ID, and protect the physical output
  from peaks when boosted apps play together. Requires a driver update.

- Retain AirPods placement monitoring briefly after macOS hides a still-connected
  audio output. Fresh in-ear events can trigger one bounded Bluetooth reconnect
  when the output fails to return, with a cooldown and respect for manual routing.
- Isolate Bluetooth recovery in a helper process with a deadline so a stalled
  connection cannot block the menu bar or audio callbacks.
- Defer a removal-related Play until the recovered AirPods output is running.

## 0.6.0 - 2026-08-04

- Added bounded-latency clock-drift compensation for independent virtual and
  physical output clocks.
- Discard stale multi-second audio backlog and smoothly interpolate the
  occasional extra or repeated source frame.
- Report the physical destination and relay presentation latency through the
  virtual output so media clients can maintain audio/video synchronization.
- Forward an idempotent media Pause when the active headphone output disconnects.
- Pause media when the active AirPods are removed and resume only when the App
  previously paused that playback, using local Bluetooth proximity broadcasts.
- Avoid the entitlement-gated MediaRemote playback-state query and infer recent
  playback from virtual-audio producer progress, preventing an AirPods-removal crash.
- Reassert Pause once after 750 ms while an AirPod remains removed, covering media
  clients such as Chrome that briefly acknowledge Pause and immediately resume.
- Resume playback immediately after AirPods report a worn-again transition,
  while still requiring SpeakerRouter to have paused it after removal.
- Read real-time playback state through the BSD-licensed MediaRemote Adapter
  helper, retain a one-shot Pause retry, allow explicit playback with one bud,
  reset removal state after that explicit override, and retain audio-frame
  activity as a fallback when the helper is unavailable.
- Observe connected-AirPods AACP placement events through a narrowly filtered
  system log stream, retaining proximity advertisements as a fallback when
  connected-device placement is not rebroadcast over BLE.

## 0.5.1 - 2026-08-03

- Blocked routing when the installed HAL driver does not match the bundled
  version, replacing a low-level shared-transport error with an update prompt.
- Wait for `coreaudiod` to load the replacement driver before reconnecting the
  shared-memory transport.

## 0.5.0 - 2026-08-03

- Replaced virtual-input capture with a private shared-memory audio transport.
- Removed microphone access from the App and eliminated the recording indicator.
- Added guarded in-app driver installation, update, reinstall, and removal.
- Added callback-liveness recovery and same-route failure circuit breaking.
- Moved Core Audio enumeration off the main thread to prevent UI hangs.
- Added macOS App and resolution-independent menu bar icons.
- Removed temporary live diagnostics, debug-window hooks, the diagnostics CLI,
  obsolete ring-buffer code, and stale sample-project files.
- Added public build, contribution, security, troubleshooting, and licensing
  documentation.
