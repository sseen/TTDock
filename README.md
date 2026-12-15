# TTDock

English | [简体中文](README_CN.md)

[![macOS](https://img.shields.io/badge/macOS-14.6%2B-blue.svg)](https://www.apple.com/macos/)
[![Swift](https://img.shields.io/badge/Swift-5-orange.svg)](https://swift.org/)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Releases](https://img.shields.io/badge/Releases-GitHub-brightgreen.svg)](https://github.com/sseen/TTDock/releases)

Bring **Windows 11-style click-to-toggle** behavior to every application icon on the macOS Dock.

On macOS, clicking a Dock icon of an already-active app does nothing. **TTDock** lets you click the Dock icon again to hide the app immediately, and click it once more to bring it back—making single-handed mouse/trackpad window switching effortless.

---

## ✨ Features

### Click-to-Toggle Dock Behavior

| App State | User Action | Result |
| --- | --- | --- |
| Hidden | Click Dock icon | 🔼 Show and activate app |
| Visible & Frontmost | Click Dock icon | 🔽 Hide app |
| Visible & In Background | Click Dock icon | 🔼 Bring app to front (handled by macOS) |

### Highlighted Capabilities

- **Works Across All Dock Modes**: Supports Bottom, Left, and Right Dock positions as well as **Automatically hide and show the Dock** via Accessibility tree element inspection.
- **Gravity Ball Hide Statistics**: Interactive main window with physics-simulated balls tinted by each app icon's average color, paired with a daily app ranking list and a popup calendar date picker (retains up to 30 days locally).
- **Guided Permission Onboarding**: Built-in sheet guides you through granting **Accessibility** and **Input Monitoring** permissions on first launch or from the menu bar.
- **Menu Bar & Preferences**: Quick menu bar toggles, preferences window with animation type/speed controls and window preview, plus built-in **Sparkle** auto-updates.
- **Privacy First**: Runs 100% locally with zero network telemetry or analytics.

---

## 🚀 Installation

### Option 1: Download Pre-built DMG

1. Download the latest `TTDock-*.dmg` from [GitHub Releases](https://github.com/sseen/TTDock/releases).
2. Open the DMG and drag `TTDock.app` into **Applications**.
3. Launch **TTDock** and follow the on-screen permission guide.

### Option 2: Build from Source

#### Requirements

- macOS 14.6 or later
- Xcode 16 or later

#### Steps

1. Clone the repository:
   ```bash
   git clone https://github.com/sseen/TTDock.git
   cd TTDock
   ```
2. Open the Xcode project:
   ```bash
   open TTDock.xcodeproj
   ```
3. Wait for Swift Package Manager to resolve the **Sparkle** dependency.
4. Select the `TTDock` target → **Signing & Capabilities**, choose your own **Team** (and update the **Bundle Identifier** if needed).
5. Build and run with `Cmd + R`.

---

## ⚙️ Permissions Setup

TTDock requires **two** macOS privacy permissions to inspect Dock items and detect global Dock clicks:

1. **Accessibility** — Reads Dock UI elements via the macOS Accessibility API to identify which app icon was clicked (including when Dock Auto-Hide is enabled).
2. **Input Monitoring** — Listens for global mouse click events on the Dock area.

On first launch, TTDock presents a guided sheet to help you grant both permissions. You can also configure them manually in **System Settings → Privacy & Security**:

- **Privacy & Security → Accessibility** → Enable **TTDock**
- **Privacy & Security → Input Monitoring** → Enable **TTDock**

> Tip: When rebuilding locally from Xcode, macOS may treat the new build signature as a different binary—toggle TTDock off and back on in both permission panes if clicks stop registering.

---

## ⚠️ Known Limitations

1. **App Sandbox Disabled**: Global event monitoring and cross-app control require `ENABLE_APP_SANDBOX = NO`, so TTDock cannot be distributed through the Mac App Store.
2. **No Custom Hide Animation for Third-Party Apps**: Due to macOS process isolation, `NSRunningApplication.hide()` / `unhide()` have no system-level custom animation. See [docs/ANIMATION_ANALYSIS.md](docs/ANIMATION_ANALYSIS.md) for the technical details.
3. **System Apps**: Certain system processes (such as Finder in specific states) may refuse to hide or behave differently under macOS restrictions.

---

## 📚 Documentation & Contributing

- [Development Guide (中文)](DEVELOPMENT.md) — Architecture, module breakdown, build & release notes
- [Auto-Hide Dock Debugging Postmortem (中文)](docs/AUTOHIDE_DOCK_DEBUGGING.md)
- [Animation Technical Analysis (中文)](docs/ANIMATION_ANALYSIS.md)
- [Sparkle Auto-Update Setup (中文)](docs/SPARKLE_SETUP.md)
- [Contributing Guidelines](CONTRIBUTING.md)

---

## 📄 License

TTDock is released under the [MIT License](LICENSE).

## 🙏 Acknowledgements

Inspired by the Windows 11 taskbar click-to-minimize/restore workflow, and powered by [Sparkle](https://github.com/sparkle-project/Sparkle) for macOS auto-updates.
