# TTDock

[English](README.md) | 简体中文

[![macOS](https://img.shields.io/badge/macOS-14.6%2B-blue.svg)](https://www.apple.com/macos/)
[![Swift](https://img.shields.io/badge/Swift-5-orange.svg)](https://swift.org/)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Releases](https://img.shields.io/badge/Releases-GitHub-brightgreen.svg)](https://github.com/sseen/TTDock/releases)

为 macOS 程序坞（Dock）的所有应用带来 **Windows 11 风格** 的点击切换体验。

在 macOS 默认行为下，点击当前已处于前台的应用 Dock 图标不会产生任何操作。**TTDock** 让你可以再次点击 Dock 图标直接隐藏该应用，再点一次即可恢复显示，用鼠标或触控板即可轻松完成单手窗口切换。

---

## ✨ 功能特性

### Dock 点击切换行为

| 当前状态 | 用户操作 | 结果 |
| --- | --- | --- |
| 应用已隐藏 | 点击 Dock 图标 | 🔼 显示并激活应用 |
| 应用可见且在前台 | 点击 Dock 图标 | 🔽 隐藏应用 |
| 应用可见但在后台 | 点击 Dock 图标 | 🔼 激活到前台（交由 macOS 原生处理） |

### 核心能力

- **全模式 Dock 适配**：支持程序坞位于屏幕底部、左侧或右侧，并基于 Accessibility 元素树查询完整适配**自动显示和隐藏程序坞**模式。
- **重力球隐藏统计**：主窗口提供物理模拟重力球视图（球体自动提取对应应用图标平均色），配合每日应用隐藏排行与弹出式日历选择器，本地保留最近 30 天统计记录。
- **权限引导流程**：首次启动缺权限或通过状态栏菜单可弹出引导 Sheet，一步到位完成**辅助功能**与**输入监控**授权。
- **状态栏菜单与偏好设置**：提供状态栏快捷菜单、动效偏好与当前窗口动效预览面板，并集成 **Sparkle** 自动更新检查。
- **隐私安全**：完全本地运行，不收集、不上传任何统计或遥测数据。

---

## 🚀 安装使用

### 方式一：下载预编译 DMG

1. 前往 [GitHub Releases](https://github.com/sseen/TTDock/releases) 下载最新的 `TTDock-*.dmg`。
2. 打开 DMG，将 `TTDock.app` 拖入「应用程序」文件夹。
3. 启动 **TTDock**，按引导完成权限配置即可使用。

### 方式二：从源码构建

#### 系统与工具要求

- macOS 14.6 或更高版本
- Xcode 16 或更高版本

#### 构建步骤

1. 克隆仓库：
   ```bash
   git clone https://github.com/sseen/TTDock.git
   cd TTDock
   ```
2. 打开 Xcode 项目：
   ```bash
   open TTDock.xcodeproj
   ```
3. 等待 Swift Package Manager 自动拉取 **Sparkle** 依赖。
4. 在 `TTDock` Target 的 **Signing & Capabilities** 中选择你自己的开发团队（**Team**），按需修改 **Bundle Identifier**。
5. 按 `Cmd + R` 构建并运行。

---

## ⚙️ 权限配置

TTDock 需要开启以下**两项**系统隐私权限，才能准确识别 Dock 图标并监听全局 Dock 点击事件：

1. **辅助功能（Accessibility）**：通过 macOS Accessibility API 读取 Dock 元素树以确定被点击的应用图标（自动隐藏模式下同样依赖此权限）。
2. **输入监控（Input Monitoring）**：监听全局鼠标点击事件。

首次运行时会弹出权限引导窗口协助开启；你也可以手动前往「系统设置 → 隐私与安全性」配置：

- **隐私与安全性 → 辅助功能** → 开启 **TTDock**
- **隐私与安全性 → 输入监控** → 开启 **TTDock**

> 提示：从 Xcode 本地重新编译后签名会变化，如遇到点击无响应，请在上述两个权限列表中将 TTDock 关闭后重新开启。

---

## ⚠️ 注意事项

1. **已禁用 App Sandbox**：由于需要全局事件监听与跨应用窗口控制，项目配置了 `ENABLE_APP_SANDBOX = NO`，因此无法上架 Mac App Store。
2. **第三方应用无自定义隐藏动效**：受 macOS 进程隔离机制限制，`NSRunningApplication.hide()` / `unhide()` 本身不提供自定义动画效果。技术原因详见 [docs/ANIMATION_ANALYSIS.md](docs/ANIMATION_ANALYSIS.md)。
3. **部分系统应用限制**：个别系统应用（例如 Finder 在特定状态下）在系统限制下可能无法隐藏。

---

## 📚 相关文档与贡献

- [开发文档](DEVELOPMENT.md) — 架构说明、模块列表与构建发布指南
- [Auto-Hide Dock 点击检测调试实录](docs/AUTOHIDE_DOCK_DEBUGGING.md)
- [动效实现技术分析](docs/ANIMATION_ANALYSIS.md)
- [Sparkle 自动更新集成指南](docs/SPARKLE_SETUP.md)
- [贡献指南 (English)](CONTRIBUTING.md)

---

## 📄 许可证

本项目基于 [MIT License](LICENSE) 开源。

## 🙏 致谢

灵感来自 Windows 11 任务栏的点击最小化/恢复交互逻辑，应用自动更新由 [Sparkle](https://github.com/sparkle-project/Sparkle) 提供支持。
