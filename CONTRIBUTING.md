# Contributing to TTDock

Thank you for your interest in contributing to **TTDock**! Contributions of bug reports, documentation improvements, and pull requests are all welcome.

## Reporting Issues

When filing a bug report, please include:

1. **macOS version** and **Mac architecture** (Apple Silicon / Intel).
2. **Dock configuration**: position (`Bottom`, `Left`, or `Right`) and whether **Automatically hide and show the Dock** is enabled.
3. **Permissions status**: whether both **Accessibility** and **Input Monitoring** are enabled for TTDock.
4. **Steps to reproduce** and expected vs. actual behavior (console logs from Xcode or Console.app are very helpful).

## Local Development Setup

### Prerequisites

- macOS 14.6 or later
- Xcode 16 or later (project uses Swift 5 and `PBXFileSystemSynchronizedRootGroup`)
- Git

### Building Locally

1. Fork and clone the repository:
   ```bash
   git clone https://github.com/sseen/TTDock.git
   cd TTDock
   ```
2. Open the project in Xcode:
   ```bash
   open TTDock.xcodeproj
   ```
3. Wait for Swift Package Manager to resolve **Sparkle** (`2.x`).
4. In **Signing & Capabilities** for the `TTDock` target, select your own **Team** and optionally change the **Bundle Identifier** for local builds.
   - Please **do not commit** your personal `DEVELOPMENT_TEAM`, custom Bundle Identifier, or `xcuserdata` changes.
5. Build and run with `Cmd + R`.

### Permissions Tip During Local Development

Because macOS ties **Accessibility** and **Input Monitoring** grants to the app's code signature and path, rebuilding locally may require toggling TTDock off and back on (or removing and re-adding the built `TTDock.app`) in:

- **System Settings → Privacy & Security → Accessibility**
- **System Settings → Privacy & Security → Input Monitoring**

## Pull Request Guidelines

- Keep pull requests focused on a single bug fix, feature, or documentation update.
- Read [DEVELOPMENT.md](DEVELOPMENT.md) to understand the existing module boundaries before making architectural changes.
- Verify that the `TTDock` scheme builds cleanly in Xcode and manually test Dock click toggling (including Auto-Hide Dock if touching `DockClickMonitor` or `AppStateTracker`).
- Never commit personal paths, signing certificates/Team IDs, `.DS_Store`, or `xcuserdata/`.
