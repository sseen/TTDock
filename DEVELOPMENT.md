# TTDock 开发文档

## 📋 功能概述

TTDock 实现类似 Windows 11 的 Dock 栏切换功能：

| 场景 | 行为 |
|------|------|
| 窗口隐藏 | 点击 Dock 图标 → 显示窗口 |
| 窗口可见且在前台 | 点击 Dock 图标 → 隐藏窗口 |
| 窗口可见但在后台 | 点击 Dock 图标 → 将窗口带到前台 |

---

## 🏗️ 架构设计

```
┌─────────────────────────────────────────────────────────────┐
│                        AppDelegate                          │
│  ┌─────────────────────────────────────────────────────┐   │
│  │  applicationShouldHandleReopen(_:hasVisibleWindows:) │   │
│  └──────────────────────┬──────────────────────────────┘   │
│                         │                                   │
│                         ▼                                   │
│  ┌─────────────────────────────────────────────────────┐   │
│  │              WindowStateManager                      │   │
│  │  ┌─────────────────────────────────────────────┐    │   │
│  │  │  toggleMainWindow()                          │    │   │
│  │  │  - isAnyWindowVisible()                      │    │   │
│  │  │  - isAppInForeground()                       │    │   │
│  │  │  - showAllWindows() / hideAllWindows()       │    │   │
│  │  └─────────────────────────────────────────────┘    │   │
│  └──────────────────────┬──────────────────────────────┘   │
│                         │                                   │
│                         ▼                                   │
│  ┌─────────────────────────────────────────────────────┐   │
│  │              WindowProviding (Protocol)              │   │
│  │  - NSApplication.shared (生产环境)                    │   │
│  │  - MockWindowProvider (测试环境)                      │   │
│  └─────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────┘
```

---

## 📁 文件结构

```
TTDock/
├── TTDock/
│   ├── AppDelegate.swift          # 应用入口，处理 Dock 点击
│   ├── WindowStateManager.swift   # 核心逻辑，管理窗口状态
│   ├── ViewController.swift       # 视图控制器
│   └── Assets.xcassets/           # 资源文件
├── TTDockTests/
│   ├── WindowStateManagerTests.swift  # 窗口状态管理器单元测试
│   └── AppDelegateTests.swift         # AppDelegate 测试
└── DEVELOPMENT.md                 # 本文档
```

---

## 🧪 TDD 开发流程

### 阶段 1: 测试基础设施

**目标**: 建立测试环境

**步骤**:
1. 在 Xcode 中添加 Test Target: `File → New → Target → Unit Testing Bundle`
2. 命名为 `TTDockTests`
3. 将测试文件添加到 Target

### 阶段 2: WindowStateManager (核心)

**测试文件**: `TTDockTests/WindowStateManagerTests.swift`

**测试用例**:

| 测试方法 | 描述 | 预期结果 |
|----------|------|----------|
| `test_isAnyWindowVisible_whenNoWindows_shouldReturnFalse` | 没有窗口时 | 返回 false |
| `test_isAnyWindowVisible_whenHasVisibleWindow_shouldReturnTrue` | 有可见窗口时 | 返回 true |
| `test_toggleMainWindow_whenHidden_shouldShowWindow` | 窗口隐藏时切换 | 显示窗口 |
| `test_toggleMainWindow_whenVisibleAndFront_shouldHideWindow` | 窗口可见且前台时切换 | 隐藏窗口 |
| `test_toggleMainWindow_whenVisibleButNotFront_shouldBringToFront` | 窗口可见但后台时切换 | 带到前台 |

**运行测试**:
```bash
# 使用 xcodebuild 运行测试
xcodebuild test -project TTDock.xcodeproj -scheme TTDock -destination 'platform=macOS'

# 或在 Xcode 中按 Cmd+U
```

### 阶段 3: Dock 点击事件处理

**测试文件**: `TTDockTests/AppDelegateTests.swift`

**核心方法**:
```swift
func applicationShouldHandleReopen(_ sender: NSApplication, 
                                    hasVisibleWindows flag: Bool) -> Bool
```

**说明**:
- 此方法在用户点击 Dock 图标时被系统调用
- 返回 `true` 表示我们自己处理事件，阻止系统默认行为
- 内部调用 `WindowStateManager.toggleMainWindow()` 执行切换逻辑

### 阶段 4: 集成测试

**测试文件**: `TTDockTests/AppDelegateTests.swift` - `DockToggleIntegrationTests`

**测试场景**:
1. ✅ 窗口隐藏 → 点击 Dock → 显示窗口
2. ✅ 窗口可见且前台 → 点击 Dock → 隐藏窗口
3. ✅ 窗口可见但后台 → 点击 Dock → 带到前台

---

## 🔧 在 Xcode 中添加测试 Target

### 步骤 1: 创建测试 Target

1. 打开 `TTDock.xcodeproj`
2. 菜单: `File` → `New` → `Target...`
3. 选择 `macOS` → `Unit Testing Bundle`
4. 产品名称: `TTDockTests`
5. 点击 `Finish`

### 步骤 2: 添加测试文件

1. 将 `TTDockTests/` 文件夹中的文件拖入 Xcode 项目
2. 确保勾选 `TTDockTests` Target
3. 在 Build Settings 中确保 `@testable import TTDock` 可用

### 步骤 3: 运行测试

- 快捷键: `Cmd + U`
- 或点击 Test Navigator (Cmd + 6) 中的测试

---

## 📝 核心代码说明

### WindowProviding 协议

```swift
protocol WindowProviding {
    var windows: [NSWindow] { get }
    var mainWindow: NSWindow? { get }
    var keyWindow: NSWindow? { get }
    var isActive: Bool { get }
    
    func activate(ignoringOtherApps flag: Bool)
    func hide(_ sender: Any?)
}
```

**设计目的**:
- 依赖注入: 便于单元测试时注入 Mock 对象
- 解耦: `WindowStateManager` 不直接依赖 `NSApplication`
- 可测试性: 可以模拟各种窗口状态

### WindowStateManager.toggleMainWindow()

```swift
func toggleMainWindow() {
    let hasVisibleWindows = isAnyWindowVisible()
    let isInForeground = isAppInForeground()
    
    if !hasVisibleWindows {
        showAllWindows()       // 情况 1: 显示
    } else if isInForeground {
        hideAllWindows()       // 情况 2: 隐藏
    } else {
        bringToFront()         // 情况 3: 激活
    }
}
```

---

## 🐛 常见问题

### Q: 为什么使用 `applicationShouldHandleReopen` 而不是其他方法？

**A**: 这是 macOS 官方提供的处理 Dock 点击的正确方法。当用户点击 Dock 中已运行应用的图标时，系统会调用此委托方法。

### Q: 为什么返回 `true`？

**A**: 返回 `true` 告诉系统我们已经处理了此事件，不需要执行默认行为（如显示所有最小化的窗口）。

### Q: 如何处理多窗口应用？

**A**: `WindowStateManager` 已经考虑了多窗口场景:
- `isAnyWindowVisible()` 检查所有窗口
- `showAllWindows()` 显示所有隐藏的窗口
- `hideAllWindows()` 调用 `NSApplication.hide()` 隐藏整个应用

---

## 🚀 扩展功能

### 添加菜单项支持

在 `Main.storyboard` 中:
1. 添加菜单项 "切换窗口"
2. 连接到 `AppDelegate.toggleWindowVisibility(_:)`
3. 设置快捷键 (如 `Cmd + H` 替代系统默认)

### 添加状态栏支持

```swift
// 在 AppDelegate 中添加
var statusItem: NSStatusItem?

func setupStatusBar() {
    statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    statusItem?.button?.image = NSImage(systemSymbolName: "app.fill", accessibilityDescription: nil)
    statusItem?.button?.action = #selector(toggleFromStatusBar)
}

@objc func toggleFromStatusBar() {
    windowStateManager.toggleMainWindow()
}
```

---

## ✅ 测试检查清单

- [ ] `test_isAnyWindowVisible_whenNoWindows_shouldReturnFalse` ✓
- [ ] `test_isAnyWindowVisible_whenHasVisibleWindow_shouldReturnTrue` ✓
- [ ] `test_isAnyWindowVisible_whenWindowHidden_shouldReturnFalse` ✓
- [ ] `test_isAppInForeground_whenHasKeyWindow_shouldReturnTrue` ✓
- [ ] `test_isAppInForeground_whenNotActive_shouldReturnFalse` ✓
- [ ] `test_toggleMainWindow_whenHidden_shouldShowWindow` ✓
- [ ] `test_toggleMainWindow_whenVisibleAndFront_shouldHideWindow` ✓
- [ ] `test_toggleMainWindow_whenVisibleButNotFront_shouldBringToFront` ✓
- [ ] `test_toggleMainWindow_whenNoMainWindow_shouldNotCrash` ✓
- [ ] `test_showAllWindows_shouldMakeAllWindowsVisible` ✓
- [ ] `test_hideAllWindows_shouldHideApp` ✓
- [ ] `test_applicationShouldHandleReopen_shouldReturnTrue` ✓
- [ ] `test_dockClickToggle_fullFlow` (集成测试) ✓

---

## 📚 参考资料

- [NSApplicationDelegate - Apple Developer](https://developer.apple.com/documentation/appkit/nsapplicationdelegate)
- [applicationShouldHandleReopen - Apple Developer](https://developer.apple.com/documentation/appkit/nsapplicationdelegate/1428638-applicationshouldhandlereopen)
- [NSWindow - Apple Developer](https://developer.apple.com/documentation/appkit/nswindow)

