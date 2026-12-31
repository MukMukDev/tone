# tone.

A minimalist, native iPhone remote control app for the **Philips TAB5109** soundbar over Bluetooth Low Energy (BLE).

Built entirely with **SwiftUI**, **CoreBluetooth**, and **AVFoundation** — zero external dependencies, no account, no cloud, and instant local control.

<p align="center">
  <img src="docs/screenshots/light.png" alt="tone. Light Mode" width="22%" />
  &nbsp;
  <img src="docs/screenshots/dark.png" alt="tone. Dark Mode" width="22%" />
  &nbsp;
  <img src="docs/screenshots/glass.png" alt="tone. Glass Theme" width="22%" />
  &nbsp;
  <img src="docs/screenshots/duo.png" alt="tone. Duo Theme" width="22%" />
</p>

## Features

- **Sound Style Carousel:** Swipe or tap through `Music`, `Voice`, `Stadium`, and `Movie` with an animated frequency-curve backdrop.
- **Auto Volume:** Quick cycle between `Off` (ring), `On` (filled dot), and `Nightmode` (moon icon).
- **Sound & Device Toggles:** Direct one-tap control for **Surround Sound** (*DTS Virtual:X*), **Dialogue Enhancement**, and **LED Light**.
- **Bass & Treble Sliders:** 11-step tactile tone controls (`−5` to `+5`) with live numeric readout and readback verification.
- **Source Switching & Live Audio Format:** Switch inputs (`HDMI ARC`, `Bluetooth`, `LE Audio`, `Optical`, `USB Direct`, `Audio In`) and view the active codec & channel layout (e.g. `Dolby Digital 5.1`, `PCM 2.0`) with silence debouncing.
- **Multi-Soundbar Support:** Save, switch, and rename multiple Philips TAB5109 units locally with automatic reconnect.
- **Five Themes:** `System` (auto Light/Dark), `Light`, `Dark`, `Glass` (animated mesh wash), and `Duo` (Glass hero + automatic Light/Dark controls), plus matching Light & Dark home screen icons.
- **Tactile Feedback:** Crisp synthesized click sound combined with iOS haptic feedback on soundbar controls (respects the iPhone silent switch and mixes cleanly with playing audio).
- **Typography:** Uses [IBM Plex Mono](App/Fonts/OFL.txt) across the interface with natural proportions and zero artificial tracking distortion.
- **Built-in BLE Diagnostics:** Optional live TX/RX hex packet logger and `.txt` export in Settings for protocol debugging.

## Requirements

- **Xcode 16** or newer
- **iOS 17** or newer (portrait-locked iPhone app)
- **Philips TAB5109** soundbar (BLE GATT protocol documented in [PROTOCOL.md](PROTOCOL.md))

## Installation

1. Open `tone.xcodeproj` in Xcode on your Mac.
2. Select the **Tone** target → **Signing & Capabilities** and choose your Development Team (adjust the Bundle Identifier for **Tone** and **ToneTests** if needed).
3. Select your connected iPhone as the Run Destination and press **Run (⌘R)**.
4. Allow Bluetooth access and select your soundbar from the device drawer.
   *(Tip: Disconnect the official Philips Entertainment app if the soundbar does not appear or refuses connections.)*

## Architecture

| File | Responsibility |
| --- | --- |
| [`App/ToneApp.swift`](App/ToneApp.swift) | App entry point, portrait orientation lock, and `-ToneDemo` simulator launch mode |
| [`App/SoundbarView.swift`](App/SoundbarView.swift) | SwiftUI interface, sticky header, right-side drawers, EQ curve, custom tactile click & haptics |
| [`App/ThemeManager.swift`](App/ThemeManager.swift) | Design tokens for `System`, `Light`, `Dark`, `Glass`, and `Duo` plus animated `GlassBackground` |
| [`App/SoundbarViewModel.swift`](App/SoundbarViewModel.swift) | Sequential BLE command queue, write confirmation, readback verification, audio-format silence debouncing, and device store |
| [`App/BluetoothManager.swift`](App/BluetoothManager.swift) | CoreBluetooth central manager, discovery, GATT notify subscription, and automatic reconnect with backoff |
| [`App/PhilipsProtocol.swift`](App/PhilipsProtocol.swift) | Philips TAB5109 commands, status decoding, inputs, profiles, tone levels, and audio codec/channel parsing |
| [`App/Packet.swift`](App/Packet.swift) | 13-byte binary frame encoder/decoder with BSD checksum and packet checksum validation |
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
