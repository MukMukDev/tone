# tone.

A minimalist, native iPhone remote control app for the **Philips TAB5109** soundbar over Bluetooth Low Energy (BLE).

Built entirely with **SwiftUI**, **UIKit**, **CoreBluetooth**, **WidgetKit**, **ActivityKit**, and **AVFoundation** — zero external dependencies, no account, no cloud, and instant local control.

<p align="center">
  <img src="docs/screenshots/light.png" alt="tone. Light Mode" width="22%" />
  &nbsp;
  <img src="docs/screenshots/dark.png" alt="tone. Dark Mode" width="22%" />
  &nbsp;
  <img src="docs/screenshots/glass.png" alt="tone. Glass Theme" width="22%" />
  &nbsp;
  <img src="docs/screenshots/settings.png" alt="tone. Settings Drawer" width="22%" />
</p>

## Features

- **Infinite Sound Style Carousel:** Swipe smoothly (with infinite wrap-around) or tap through `Music`, `Voice`, `Movie`, and `Stadium` with an animated frequency-curve backdrop.
- **Per-Style Smart Memory:** Automatically remembers your preferred **Surround Sound**, **Dialogue Enhancement**, **Bass**, and **Treble** settings per Sound Style and per soundbar — and restores them silently whenever you switch styles.
- **Auto Volume & Nightmode Schedule:** Quick cycle between `Off` (ring), `On` (filled dot), and `Nightmode` (moon icon), plus an optional daily **Automatic Nightmode** schedule window in Settings.
- **Sound & Device Toggles:** Direct one-tap control for **Surround Sound** (*DTS Virtual:X*), **Dialogue Enhancement**, and **LED Light**.
- **Scroll-Safe Recessed Bass & Treble Sliders:** 11-step bipolar tone controls (`−5` to `+5`) with recessed grooves, live numeric readout, readback verification, and directional gesture lock so vertical scrolling never triggers accidental changes.
- **Source Switching & Live Audio Format:** Switch inputs (`HDMI ARC`, `Bluetooth`, `LE Audio`, `Optical`, `USB Direct`, `Audio In`) and view the active codec & channel layout (e.g. `Dolby Digital 5.1`, `PCM 2.0`) with silence debouncing.
- **Auto-Hiding Sliding Header:** Slim soundbar and settings buttons glide out of view after connecting (and 5 seconds after closing a menu) to keep the interface calm; swipe left on the header anytime to bring them back.
- **Smart Multi-Soundbar Support:** Save, switch, and rename multiple Philips TAB5109 units locally. Automatically switches to another reachable saved soundbar when the last-used unit is out of range, or shows a quick selector under *Connecting*.
- **Lock Screen Widgets & Live Activity:** Includes circular and rectangular Lock Screen launch widgets plus a **Live Activity** (Lock Screen banner & Dynamic Island) showing the connected soundbar, active Sound Style, Nightmode status, source, and audio format.
- **Four Themes:** `System` (auto Light/Dark), `Light`, `Dark` (Carbon), and `Glass` (animated mesh wash), plus optically centered Light & Dark home screen icons.
- **Tactile Feedback & 440 Hz Reference Tone:** Crisp synthesized click sound combined with iOS haptic feedback on soundbar controls and header paging (respects the silent switch and mixes cleanly with playing audio), plus a 440 Hz reference tone when tapping the `tone.` wordmark or plucking the footer string.
- **Typography & Localization:** Uses [IBM Plex Mono](App/Fonts/OFL.txt) across the interface with English and German (`de`) localization.
- **Built-in Diagnostics:** Optional **Show touches** overlay for screen recordings and live TX/RX hex **Bluetooth packet log** with `.txt` export in Settings.

## Requirements

- **Xcode 16** or newer
- **iOS 17** or newer (portrait-locked iPhone app)
- **Philips TAB5109** soundbar (BLE GATT protocol documented in [PROTOCOL.md](PROTOCOL.md))

## Installation

1. Open `tone.xcodeproj` in Xcode on your Mac.
2. Select the **Tone** and **ToneWidgets** targets → **Signing & Capabilities** and choose your Development Team (adjust the Bundle Identifiers if needed).
3. Select your connected iPhone as the Run Destination and press **Run (⌘R)**.
4. Allow Bluetooth access and select your soundbar from the device drawer.
   *(Tip: Disconnect the official Philips Entertainment app if the soundbar does not appear or refuses connections.)*

## Architecture

| File | Responsibility |
| --- | --- |
| [`App/ToneApp.swift`](App/ToneApp.swift) | App entry point, portrait orientation lock, and `-ToneDemo` simulator launch mode |
| [`App/SoundbarView.swift`](App/SoundbarView.swift) | SwiftUI + UIKit interface, auto-hiding paged header, infinite Sound Style pager, native slide-in drawers, EQ curve, touch visualizer, custom tactile click & haptics |
| [`App/ThemeManager.swift`](App/ThemeManager.swift) | Design tokens for `System`, `Light`, `Dark`, and `Glass` plus animated `GlassBackground` |
| [`App/SoundbarViewModel.swift`](App/SoundbarViewModel.swift) | Sequential BLE command queue, per-style setting memory, smart multi-soundbar auto-connect, automatic Nightmode schedule, audio-format silence debouncing, and device store |
| [`App/BluetoothManager.swift`](App/BluetoothManager.swift) | CoreBluetooth central manager, parallel discovery while connecting, GATT notify subscription, and automatic reconnect with backoff |
| [`App/PhilipsProtocol.swift`](App/PhilipsProtocol.swift) | Philips TAB5109 commands, status decoding, inputs, profiles, tone levels, and audio codec/channel parsing |
| [`App/Packet.swift`](App/Packet.swift) | 13-byte binary frame encoder/decoder with BSD checksum and packet checksum validation |
| [`App/ToneActivityAttributes.swift`](App/ToneActivityAttributes.swift) | Shared `ActivityAttributes` model between the app and widget extension |
| [`App/LiveActivityManager.swift`](App/LiveActivityManager.swift) | Starts, updates, and ends Live Activities in sync with the connected soundbar |
| [`Widgets/ToneWidgetsBundle.swift`](Widgets/ToneWidgetsBundle.swift) | Lock Screen launch widgets (`.accessoryCircular`, `.accessoryRectangular`) and Live Activity (Lock Screen banner & Dynamic Island) |
| [`App/SimulatedSoundbar.swift`](App/SimulatedSoundbar.swift) | Local in-memory soundbar simulator for Xcode Previews, UI demos, and unit tests |
| [`Tests/PacketTests.swift`](Tests/PacketTests.swift) | Golden-vector frame tests, protocol decoding tests, and simulated round-trip tests |

## Development & Testing

- **Unit Tests:** Run **Product → Test (⌘U)** with the `Tone` scheme on any iOS Simulator. Tests verify all golden vectors from [PROTOCOL.md](PROTOCOL.md), checksum validation, audio format notifications, and full simulated round-trips.
- **Simulator Demo Mode:** Pass `-ToneDemo` as a launch argument (or use the `Simulated TAB5109` SwiftUI Preview) to run the app with two simulated soundbars without Bluetooth hardware.
- **BLE Packet Logging:** Enable **Bluetooth packet log** under **Settings → Diagnostics** (or enable the `-ToneBLELog` launch argument in the `Tone` scheme) to capture and export raw TX/RX frames.

## Documentation

- [PROTOCOL.md](PROTOCOL.md) — Reverse-engineered 13-byte BLE GATT protocol specification and captured test vectors for the Philips TAB5109.
- [ROADMAP.md](ROADMAP.md) — Verification log and future ideas.

## License & Fonts

- Includes **IBM Plex Mono** under the [SIL Open Font License 1.1](App/Fonts/OFL.txt).
