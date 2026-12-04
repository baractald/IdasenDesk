<p align="center">
  <img src="Resources/AppIcon.png" width="128" height="128" alt="IdasenDesk App Icon" />
</p>

<h1 align="center">IdasenDesk</h1>

<p align="center">
  A lightweight, native macOS menu bar controller for <strong>IKEA IDÅSEN</strong> standing desks (LINAK DPG1C Bluetooth controller), written in pure Swift &amp; SwiftUI.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14.0%2B-0A84FF?style=flat-square" alt="macOS 14.0+" />
  <img src="https://img.shields.io/badge/Swift-6.0-F05138?style=flat-square" alt="Swift 6.0" />
  <img src="https://img.shields.io/badge/License-GPL--3.0-blue?style=flat-square" alt="License: GPL-3.0" />
</p>

---

## Features

- **Menu Bar Native (`LSUIElement`)** — Lives cleanly in your macOS menu bar with optional live height readout (`cm` or `inch`) and zero Dock clutter.
- **4 Custom Presets & Smart Sit/Stand Toggle** — Pre-configured Sit (`73.0 cm`) and Stand (`110.0 cm`) presets plus two extra slots. Right-click any preset tile to save the current desk height, or trigger smart Sit/Stand toggling with one click.
- **Press-and-Hold Fine Adjustment & Emergency Stop** — Smooth continuous Up/Down jogging while held, plus an instant Stop action.
- **Global Shortcuts Without Accessibility Permissions** — Powered by Carbon `RegisterEventHotKey`, so global hotkeys work across full-screen apps without requesting sensitive Accessibility access.
- **LINAK Safety Watchdog & Automatic Fallback** — Streams target heights with a `200 ms` watchdog loop, automatically detects obstructions or manual paddle intervention to abort safely, and falls back to `99fa0002` closed-loop drive if a controller firmware revision ignores `99fa0031`.
- **Automatic Wake Reconnect** — Reconnects silently to your paired desk on launch and after Mac sleep/wake (`NSWorkspace.didWakeNotification`).
- **Multi-Language Support** — Automatically follows your macOS system language (English, Svenska, 简体中文, 繁體中文; falls back to English) with instant switching in **Settings → General**.
- **Desk Thickness Calibration & Mock Mode** — Supports `±10.0 cm` calibration offset and a built-in `MockDeskController` for testing UI and shortcuts without physical hardware.

---

## Installation

1. Download **`IdasenDesk.dmg`** from [GitHub Releases](../../releases).
2. Open the disk image and drag **`IdasenDesk.app`** into **Applications**.
3. Launch **IdasenDesk** (signed with Developer ID & Apple-notarized, including offline Gatekeeper stapling).

### First-Time Bluetooth Pairing

1. Press and hold the small Bluetooth button on the side of the under-desk LINAK controller for **2–3 seconds** until the LED blinks blue.
2. Click the menu bar icon → **Settings → Device** → **Scan** and select your desk (`Desk ...`).
3. Confirm the macOS Bluetooth pairing prompt.

---

## Built-In Global Shortcuts

These four non-conflicting combinations are enabled out of the box on first launch:

| Action | Default Shortcut |
| :--- | :--- |
| Preset 1 (Sit) | `⌃⌥⌘↓` |
| Preset 2 (Stand) | `⌃⌥⌘↑` |
| Smart Sit / Stand Toggle | `⌃⌥⌘D` |
| Emergency Stop | `⌃⌥⌘S` |

Record, modify, clear, or restore defaults anytime in **Settings → Shortcuts** (press `Esc` to cancel recording, `Delete` to clear).

---

## Building & Packaging from Source

Requires **macOS 14+** and **Swift 6 Command Line Tools** (`Xcode.app` is not required).

```bash
# Run unit tests (Swift Testing)
swift test --disable-xctest \
  -Xswiftc -load-plugin-library \
  -Xswiftc /Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/testing/libTestingMacros.dylib

# Build release bundle dist/IdasenDesk.app (auto-detects Developer ID cert in Keychain, or falls back to ad-hoc)
./scripts/build-app.sh
```

### Signing & Notarization (Optional, for Distribution)

1. Save your `notarytool` credentials once in your macOS Keychain:
   ```bash
   xcrun notarytool store-credentials "work.oneman.applenotary" --team-id "<YOUR_TEAM_ID>"
   ```
2. Notarize `dist/IdasenDesk.app`, build & notarize `dist/IdasenDesk.dmg`, and staple offline tickets to both:
   ```bash
   ./scripts/notarize.sh
   # Or override profile: NOTARY_PROFILE="your-profile" ./scripts/notarize.sh
   ```

---

## Hardware & Protocol Notes

Built for **IKEA IDÅSEN** standing desks using the **LINAK DPG1C** BLE GATT profile (`62.0 cm` mechanical base height, `0.1 mm` raw resolution):

| Role | Service UUID | Characteristic UUID |
| :--- | :--- | :--- |
| Control Commands (`UP`/`DOWN`/`STOP`/`WAKEUP`) | `99fa0001-338a-1024-8a49-009c0215f78a` | `99fa0002-338a-1024-8a49-009c0215f78a` |
| DPG Configuration | `99fa0010-338a-1024-8a49-009c0215f78a` | `99fa0011-338a-1024-8a49-009c0215f78a` |
| Height & Speed (Read / Notify) | `99fa0020-338a-1024-8a49-009c0215f78a` | `99fa0021-338a-1024-8a49-009c0215f78a` |
| Reference Target Height | `99fa0030-338a-1024-8a49-009c0215f78a` | `99fa0031-338a-1024-8a49-009c0215f78a` |

---

## License

This project is licensed under the **GNU General Public License v3.0** — see the [LICENSE](LICENSE) file for details.
