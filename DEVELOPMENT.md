# TTDock 开发文档

本文档面向希望了解 TTDock 内部架构、权限机制与本地构建发布流程的开发者。

## 环境与依赖要求

- **操作系统**：macOS 14.6 或更高版本
- **开发工具**：Xcode 16 或更高版本（项目采用 `objectVersion = 77` 与 `PBXFileSystemSynchronizedRootGroup`）
- **Swift 版本**：Swift 5
- **第三方依赖**（Swift Package Manager）：[Sparkle](https://github.com/sparkle-project/Sparkle) 2.x

## 核心架构

TTDock 以 `TTDockService` 为核心服务单例，协调事件监听、应用状态追踪、窗口控制与统计展示：

```text
┌──────────────────────────────────────────────────────────────────────┐
│                         TTDockService (单例)                          │
├──────────────────────┬───────────────────────┬───────────────────────┤
│   DockClickMonitor   │    AppStateTracker    │  AppWindowController  │
│  全局点击 + AX 识别   │  切换决策 + 状态防抖   │   隐藏 / 显示 / 激活   │
└──────────┬───────────┴───────────┬───────────┴───────────────────────┘
           │                       │
           ▼                       ▼
  RunningAppsManager      HideStatisticsManager
  (NSWorkspace 列表)      (UserDefaults 本地统计)
                                   │
                                   ▼
                     ViewController + GravityBallView
                     (重力球物理统计 + 应用排行 + 日历)
```

### 各模块职责

| 模块 | 职责说明 |
|------|----------|
| `AppDelegate` | 应用生命周期管理、状态栏菜单、权限引导触发、Sparkle 自动更新（`SPUStandardUpdaterController`） |
| `TTDockService` | 整合监听、追踪、窗口控制与运行应用管理的服务协调层 |
| `DockClickMonitor` | 结合全局鼠标监听（`NSEvent`）与 Accessibility 树递归查询（`AXUIElement`），识别 Dock 区域点击及目标 Bundle ID，记录点击前的 `frontAppBeforeClick` |
| `AppStateTracker` | 基于 `wasAlreadyFrontmost`、`isHidden` 与 `hiddenByUserStates` 决策切换动作（`show` / `hide` / `none`），并处理防抖、延迟隐藏与 `isHidden` 重试校验 |
| `AppWindowController` | 封装 `NSRunningApplication` 的 `hide()`、`unhide()`、`activate()` 调用 |
| `RunningAppsManager` | 通过 `NSWorkspace` 获取在 Dock 中展示的常规运行应用 |
| `WindowStateManager` | 管理 TTDock 自身主窗口的显示与隐藏切换 |
| `HideStatisticsManager` | 本地记录每次隐藏操作（`UserDefaults` 存储，默认保留最近 30 天），按日聚合排行数据 |
| `ViewController` | 主界面控制器：展示当日隐藏总数、日期切换与弹出日历、重力球卡片与应用排行列表 |
| `GravityBallView` | 基于 `CVDisplayLink` 与图标平均色提取的重力球物理模拟视图 |
| `PermissionsGuideWindowController` | 首次缺权限或菜单触发的权限引导 Sheet（辅助功能 + 输入监控） |
| `PreferencesWindowController` | 动效偏好设置与当前窗口动效预览面板 |
| `SettingsManager` | 动效开关、类型、速度与时长的 `UserDefaults` 持久化管理 |

> **历史保留组件说明**：
> - `AnimationController.swift` 以及 `StatisticsWindowController.swift` 中的旧版 `StatisticsWindowController` / `BarChartView` 目前未被主流程调用（当前仅 `ViewController` 使用了 `StatisticsWindowController.swift` 中的 `StatsListItemView`）。

## 项目结构

```text
TTDock/
├── TTDock/
│   ├── AppDelegate.swift
│   ├── AppStateTracker.swift
│   ├── AppWindowController.swift
│   ├── AnimationController.swift          # 未使用（历史保留）
│   ├── DockClickMonitor.swift
│   ├── GravityBallView.swift
│   ├── HideStatisticsManager.swift
│   ├── PermissionsGuideWindowController.swift
│   ├── PreferencesWindowController.swift
│   ├── RunningAppsManager.swift
│   ├── SettingsManager.swift
│   ├── StatisticsWindowController.swift   # 含仍在使用的 StatsListItemView
│   ├── TTDockService.swift
│   ├── ViewController.swift
│   ├── WindowStateManager.swift
│   ├── TTDock.entitlements
│   ├── Assets.xcassets/
│   ├── Base.lproj/Main.storyboard
│   └── ttdock.icon/
├── TTDockTests/                           # 单元测试源码（当前尚未接入 Xcode Test Target）
│   ├── AppDelegateTests.swift
│   ├── AppStateTrackerTests.swift
│   ├── AppWindowControllerTests.swift
│   ├── DockClickMonitorTests.swift
│   ├── HideStatisticsManagerTests.swift
│   ├── IntegrationTests.swift
│   ├── RunningAppsManagerTests.swift
│   ├── SettingsManagerTests.swift
│   └── WindowStateManagerTests.swift
├── docs/
│   ├── ANIMATION_ANALYSIS.md              # 第三方应用隐藏动效的技术限制分析
│   ├── AUTOHIDE_DOCK_DEBUGGING.md         # Auto-Hide Dock 点击检测调试实录
│   └── SPARKLE_SETUP.md                   # Sparkle 自动更新集成与发布指南
├── scripts/
│   ├── generate_icons.sh
│   ├── increment_build.sh
│   ├── release.sh                         # 一键打包、公证与 GitHub Release 发布脚本
│   └── sparkle_release.sh
├── appcast.xml                            # Sparkle 更新源模板
├── CONTRIBUTING.md
├── LICENSE
├── README.md
└── README_CN.md
```

## 关键技术细节

### 1. 切换判断与延迟校验机制
- **点击前前台判断（`wasAlreadyFrontmost`）**：在用户点击 Dock 图标瞬间先记录点击前的最前端应用。只有当被点击应用在点击前已在前台且可见时，才执行隐藏；若在后台，则交由系统激活而不误隐藏。
- **延迟隐藏与状态校验**：由于点击 Dock 图标时 macOS 会先触发系统激活流程，立即 `hide()` 容易被系统激活打断；因此当前在 `AppStateTracker` 中采用 `0.15s` 延迟后执行隐藏，并以 `app.isHidden` 实际状态进行最多 3 次校验重试（兼容 macOS 27 起 `NSRunningApplication.hide()` 返回 `false` 的行为）。

### 2. Auto-Hide Dock 点击识别
- 当 Dock 开启自动隐藏时，直接读取 Dock 窗口 Frame 往往返回 `0` 宽度。`DockClickMonitor` 直接通过 Accessibility API 递归遍历 Dock 元素树中的 `AXList` / `AXGroup` 容器，定位命中的 `AXDockItem` 并提取其应用 Bundle ID。详见 [Auto-Hide Dock 调试实录](docs/AUTOHIDE_DOCK_DEBUGGING.md)。

### 3. 权限与签名配置
- **App Sandbox 已关闭**（`ENABLE_APP_SANDBOX = NO`），**Hardened Runtime 已开启**（`ENABLE_HARDENED_RUNTIME = YES`）。
- 运行时需要两项系统权限：
  1. **辅助功能（Accessibility）**：`AXIsProcessTrusted()`，用于查询 Dock Accessibility 元素树。
  2. **输入监控（Input Monitoring）**：`CGPreflightListenEventAccess()`，用于监听全局鼠标点击事件。
- 在 Xcode 的 **Set Build Number** Run Script 阶段，构建版本号会自动读取 `git rev-list HEAD --count` 写入产物的 `CFBundleVersion`。

### 4. 测试状态说明
- `TTDockTests/` 目录保留了 9 个单元测试文件，但目前 `TTDock.xcodeproj` 中尚未配置对应的 Test Target，因此暂不支持直接通过 `Cmd + U` 或 `xcodebuild test` 执行；运行验证以 Xcode 构建启动后进行实际 Dock 点击交互测试为主。

## 发布与自动更新

- 预编译 DMG 与 Sparkle `appcast.xml` 均托管在本仓库 [`sseen/TTDock`](https://github.com/sseen/TTDock)。
- 通过 [`scripts/release.sh`](scripts/release.sh) 发布时，请通过环境变量注入签名信息（不要硬编码到仓库中）：

```bash
export DEVELOPER_ID="Developer ID Application: Your Name (TEAM_ID)"
export TEAM_ID="TEAM_ID"
# RELEASE_REPO 默认为 sseen/TTDock，Fork 自建分发时可按需覆盖：
# export RELEASE_REPO="<your-github-username>/TTDock"
./scripts/release.sh
```

更多 Sparkle 配置与签名步骤请参阅 [Sparkle 自动更新集成指南](docs/SPARKLE_SETUP.md)。

## 相关文档

- [动效实现技术分析](docs/ANIMATION_ANALYSIS.md)
- [Auto-Hide Dock 调试实录](docs/AUTOHIDE_DOCK_DEBUGGING.md)
- [Sparkle 自动更新集成指南](docs/SPARKLE_SETUP.md)
