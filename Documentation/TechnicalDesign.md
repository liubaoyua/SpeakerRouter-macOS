# SpeakerRouter Technical Design

## Audio path

```text
macOS applications and system sounds
              |
              v
SpeakerRouter virtual output (system default + system sounds)
  per-client gain -> HAL mix
              |
              v
private shared memory -> master gain/mute -> peak limiter -> output AUHAL -> selected physical output
```

The virtual device exposes standard primary-volume and mute controls. This lets
macOS handle media keys and draw its native volume HUD. The app observes those
controls and maps them to a square-law software gain for useful low-volume
resolution; the physical device stays outside the system-default role. The app
never opens or changes an input device, so routing does not use the macOS
microphone-capture path.

## Components

### SpeakerRouterHAL.driver

A minimal C `AudioServerPlugIn` based on Apple's virtual-device sample. It
exposes a single stereo 32-bit floating-point output stream at 44.1 and 48 kHz
with primary volume and mute controls. The output callback writes the system
mix into a single-producer/single-consumer ring in a shared memory mapping
created by the app. A declared `CFString` custom device property carries a
one-time random mapping token to the remote driver service. The app unlinks the
name after the driver maps it.

`ProcessOutput` applies each client's gain in place before HAL mixes the
clients. It observes signal before applying gain so a muted app remains visible
while it continues to play. `WriteMix` still writes the mixed buffer directly to
the same shared ring. The control property reports activity and accepts gain
changes by registration token so an old update cannot affect a reused client ID.
The app polls outside the real-time path, resolves helper ownership by PID, and
applies the saved app setting to the current clients. It never groups unrelated
clients by a shared WebKit helper bundle ID. If macOS does not provide a usable
responsible PID or an embedded helper path, that client remains separate.

The driver is installed under `/Library/Audio/Plug-Ins/HAL`. Local builds are
universal (`arm64` and `x86_64`) and ad-hoc signed. Release DMGs also use ad-hoc
signing. They have no Developer ID signature or Apple notarization.

### Native output

With native output preferred, a readable and writable main volume control
(including Core Audio virtual main volume) selects the physical device directly.
This stops the relay and guard and detaches the app volume controller. Hardware
volume is independent of saved relay gain. The panel reports the physical nominal
rate for both paths.

### AudioRelayEngine

Creates the shared transport, attaches it to the virtual driver, and owns one
AUHAL audio unit for the physical-device output. The app has no input audio unit
or input device callback. Both the driver's writer and the app's physical-output
callback perform no allocation, file IO, logging, locks, or UI work. The app
requests 44.1 kHz for a 44.1 kHz destination and 48 kHz otherwise; the relay format is interleaved stereo
32-bit float, and output AUHAL negotiates that client format with each selected
device. Explicit sample-rate conversion outside AUHAL is not yet implemented.

An output switch follows this sequence:

1. Ramp current software gain to silence.
2. Stop and destroy the physical-output AUHAL and disconnect the old mapping.
3. Create and attach a fresh shared mapping, then configure the new output AUHAL.
4. Start the selected physical output before making the virtual device default.
5. Ramp to the new device's remembered gain.

Underruns output silence. The physical callback keeps the shared ring inside a
bounded low-latency window. Normal clock error is absorbed by consuming one
extra or one fewer source frame per callback with linear interpolation; an
already stale multi-second backlog is discarded to the current latency target.
After master gain, a stereo-linked limiter protects the physical output from
overload, with immediate attack, a short hold for bass peaks, gradual release
and no added audio buffering.
The virtual driver reports the physical device, stream, safety, buffer, and
relay latency so media clients can account for wireless presentation delay.
The shared header tracks the physical render callback frame count for route
health. While the menu's sound ribbon is visible, the app measures the stereo
peak after the limiter and publishes it to a process-local lock-free atomic.
The UI consumes that peak about 30 times per second and smooths the motion.
Hiding the panel or the ribbon cancels the UI task and clears the peak. The
render callback then skips the sample scan. No samples are retained by the
meter and it requires no driver or shared-memory protocol changes.

### OutputDeviceRepository

Enumerates Core Audio output devices, identifies them by stable device UID, and
listens for device-list, liveness, name, transport, and sample-rate changes.
Virtual and aggregate devices are not eligible physical destinations to prevent
feedback loops.

Default classification:

- Bluetooth outputs and names containing AirPods, buds, headphone, headset, or
  their Chinese equivalents: headphones.
- HDMI and DisplayPort: display.
- Built-in output: built-in speaker unless its active source identifies a
  headphone port.
- USB: headphones only when the name or terminal source identifies a headset;
  otherwise other.

Classification only chooses the initial insertion point. The user's explicit
device order is authoritative afterward.

### RoutingController

The controller owns `RoutingState` and applies one deterministic policy:

```text
manual lock online -> locked device
manual lock offline -> clear lock, highest-priority online device
no manual lock      -> highest-priority online device
no physical output  -> stop relay and wait for a device-list change
```

The lock and all device preferences persist across app launches. Discovery uses
UID rather than display name so renaming and localization do not lose settings.
For switchable built-in hardware, the routing identity combines the hardware UID
and active output data-source ID. Wired headphones and the built-in speaker can
therefore keep separate priority and volume even when Core Audio exposes them as
the same hardware device.

### SpeakerRouterApp

The AppKit delegate creates a status item at login and keeps its panel hidden
until the user clicks the icon. The panel hosts the SwiftUI controls and settings.
Declaring a separate SwiftUI `Settings` scene can open a blank window at login.

The panel lists online and offline devices, permits manual selection and
reordering, shows the active output, and controls the per-device volume.
The app owns the relay lifecycle. When the active headphone route disappears,
it sends MediaRemote's idempotent Pause command before selecting a fallback.
macOS has no public API for querying or
controlling another app's media session, so routing continues even if media
control is unavailable and never requests Accessibility access.

While an AirPods output is active, the App launches a narrowly filtered
`/usr/bin/log stream` for `bluetoothd` AACP in-ear updates matching the active
device's Bluetooth address. This connected-device channel reports each bud
immediately even when macOS does not rebroadcast placement over BLE. CoreBluetooth
proximity-status advertisements remain a secondary source. An in-ear to
out-of-ear transition first checks real-time now-playing state supplied by the
bundled BSD MediaRemote Adapter. The Adapter is loaded by Apple's entitled
`/usr/bin/perl` process and streams local JSON without artwork to the App. If the
Adapter is unavailable, the App falls back to whether the virtual driver's
producer frame count advanced recently. The inverse transition sends Play
immediately, but only if SpeakerRouter previously requested Pause.

When the active AirPods disappear from Core Audio but remain connected over
Bluetooth, the App retains their placement monitor while using the normal
fallback output; a recovery deadline of 120 seconds starts after fresh in-ear
evidence, so a longer removal does not disable recovery. A live in-ear event (never the synthetic
startup baseline) permits one reconnect after two seconds of missing output and
one second of stable worn state. A 30-second cooldown spans recovery episodes.
The user's priority order and manual lock are reevaluated before recovery; a
real Bluetooth disconnect, different manual choice, or expiry cancels it.
The bundled `SpeakerRouterBluetoothRecovery` helper uses public IOBluetooth
baseband close/open calls for that exact paired AirPods device, with a 12-second
parent deadline. Bluetooth success does not count as audio success: the App
waits for Core Audio rediscovery and a running relay before resuming playback
that it previously paused. A failed attempt leaves the fallback usable and
reports a manual-reconnect message instead of repeatedly disconnecting the buds.

A fixed 750 ms retry covers clients that briefly acknowledge Pause and then
resume. After that one-shot retry, SpeakerRouter does not continuously enforce
Pause, so the user can explicitly resume playback while wearing only one bud.
A later `playing=true` state clears the removal-pause marker without sending
another command, allowing removal of the remaining bud to request Pause again.
The App never directly calls the entitlement-gated asynchronous playback-state
function, avoiding its permission failure and callback-ABI crash. A changed
AACP log format, Bluetooth denial, an unknown advertisement, or Adapter failure
disables only the corresponding convenience path. No placement event,
advertisement, or now-playing payload is persisted or transmitted.

### SpeakerRouterGuard

A small child helper records the last known physical output and monitors an app
heartbeat. On clean termination the app restores that output itself. If the
parent exits or the heartbeat expires, the guard sets the last known physical
device as default output and system-sound output so a crashed relay cannot leave
the Mac silent.

## Persistence

The initial implementation stores a versioned JSON-compatible configuration:

- ordered device preferences keyed by UID;
- last known name, kind, and transport;
- per-device scalar volume;
- optional manual-lock UID;
- last known usable physical output UID.

Writes are atomic and occur only outside audio callbacks.
The App stores individual app volume and mute preferences separately in
`UserDefaults`, keyed by the owning application's bundle ID.

## Verification strategy

Pure Swift tests cover priority insertion, custom ordering, manual-lock
retention, lock removal on disconnect, AirPods placement parsing and playback
state transitions, volume clamping, and persistence. Core
Audio integration tests use a fake device repository first. Manual acceptance
on the Mac covers HDMI/DP, wired, Bluetooth, USB, media keys, sleep/wake,
hot-plugging, app quit, and forced termination.

`Scripts/test-driver.sh` loads a freshly built HAL bundle in a test process and
exercises two distinct clients with the same helper bundle ID, a large write
to the relay ring, and overload protection. For hardware acceptance, update the
driver from the new app, play 红果短剧 and another app at the same time, and
raise only 红果短剧 from 100% to 150% with both sources below the peak limit.
Check mute, reset, device switching, and the system volume keys on AirPods and
Mac speakers. With both apps set high, listen for clipping or pumping; repeat
红果短剧 playback on AirPods long enough to catch the previous large-batch stutter.
