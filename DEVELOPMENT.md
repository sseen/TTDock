# TTDock 开发文档

## 📋 功能概述

TTDock 为 macOS Dock 上的**所有应用**提供 Windows 11 风格的点击切换功能。

### 切换逻辑

| 场景 | 用户操作 | 结果 |
|------|----------|------|
| 应用在前台且可见 | 点击 Dock 图标 | 🔽 **隐藏**应用 |
| 应用被隐藏 | 点击 Dock 图标 | 🔼 **显示**应用 |
| 应用可见但不在前台 | 点击 Dock 图标 | 🔼 macOS **激活**应用（无额外操作） |

### 关键设计

```
🔑 核心判断依据：wasAlreadyFrontmost

当检测到 Dock 点击时：
1. 记录点击前的最前端应用 (frontAppBeforeClick)
2. 判断被点击应用是否 == frontAppBeforeClick
3. 只有当 wasAlreadyFrontmost == true 时才执行隐藏
```

---

## ✨ 新功能：动效控制

### 功能说明

用户可以选择启用或禁用窗口切换的动效：
- **启用动效**：使用系统默认的淡入淡出效果
- **禁用动效**：直接隐藏/显示，无动画

### 设置方式

1. **状态栏菜单**：点击状态栏图标 → 勾选/取消「启用动效」
2. **设置面板**：点击状态栏图标 → 设置... → 动效开关和速度调节

### 设置持久化

设置使用 `UserDefaults` 存储，重启后保留：
- `TTDock.animationEnabled`: Bool - 是否启用动效
- `TTDock.animationDuration`: Double - 动效时长（秒）

---

## 🏗️ 架构设计

```
┌─────────────────────────────────────────────────────────────┐
│                      TTDockService                          │
│                     (主服务，单例)                            │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  ┌─────────────────────────────────────────────────────┐    │
│  │              DockClickMonitor                        │    │
│  │  - 监听全局鼠标点击                                    │    │
│  │  - 检测 Dock 区域                                     │    │
│  │  - 记录 frontAppBeforeClick                          │    │
│  │  - 回调: (bundleId, wasAlreadyFrontmost)              │    │
│  └──────────────────────┬──────────────────────────────┘    │
│                         │                                    │
│                         ▼                                    │
│  ┌─────────────────────────────────────────────────────┐    │
│  │              AppStateTracker                         │    │
│  │  - 追踪 hiddenByUserStates                           │    │
│  │  - determineAction(app, wasAlreadyFrontmost)         │    │
│  │  - performToggle()                                   │    │
│  └──────────────────────┬──────────────────────────────┘    │
│                         │                                    │
│                         ▼                                    │
│  ┌─────────────────────────────────────────────────────┐    │
│  │              AppWindowController                     │    │
│  │  - hideApp() / unhideApp() / activateApp()           │    │
│  │  - 读取 SettingsManager.animationEnabled             │    │
│  └─────────────────────────────────────────────────────┘    │
│                                                              │
│  ┌─────────────────────────────────────────────────────┐    │
│  │              SettingsManager (NEW)                   │    │
│  │  - animationEnabled / animationDuration              │    │
│  │  - UserDefaults 持久化                                │    │
│  └─────────────────────────────────────────────────────┘    │
│                                                              │
│  ┌─────────────────────────────────────────────────────┐    │
│  │              PreferencesWindowController (NEW)       │    │
│  │  - 设置界面                                           │    │
│  │  - 动效开关 / 速度滑块                                 │    │
│  └─────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────┘
```

---

## 📁 文件结构

```
TTDock/
├── TTDock/
│   ├── AppDelegate.swift               # 应用入口 + 状态栏菜单
│   ├── WindowStateManager.swift        # TTDock 自身窗口管理
│   ├── RunningAppsManager.swift        # 运行应用管理
│   ├── AppWindowController.swift       # 应用窗口控制 (支持动效)
│   ├── DockClickMonitor.swift          # Dock 点击监听
│   ├── AppStateTracker.swift           # 应用状态追踪
│   ├── TTDockService.swift             # 主服务
│   ├── SettingsManager.swift           # 设置管理 (NEW)
│   └── PreferencesWindowController.swift # 设置界面 (NEW)
├── TTDockTests/
│   ├── WindowStateManagerTests.swift
│   ├── RunningAppsManagerTests.swift
│   ├── AppWindowControllerTests.swift  # 包含动效测试
│   ├── DockClickMonitorTests.swift
│   ├── AppStateTrackerTests.swift
│   ├── SettingsManagerTests.swift      # (NEW)
│   └── IntegrationTests.swift
└── DEVELOPMENT.md
```

---

## 🧪 TDD 测试用例

### SettingsManager 测试

| 测试方法 | 描述 |
|----------|------|
| `test_animationEnabled_default_shouldBeTrue` | 默认启用动效 |
| `test_animationEnabled_setTrue_shouldPersist` | 启用设置持久化 |
| `test_animationEnabled_setFalse_shouldPersist` | 禁用设置持久化 |
| `test_animationEnabled_shouldPersistAcrossInstances` | 跨实例持久化 |
| `test_animationDuration_default_shouldBeReasonable` | 默认时长合理 |
| `test_animationDuration_set_shouldPersist` | 时长设置持久化 |
| `test_resetToDefaults_shouldRestoreDefaultValues` | 重置功能 |

### AppWindowController 动效测试

| 测试方法 | 描述 |
|----------|------|
| `test_hideApp_withAnimationEnabled_shouldUseAnimation` | 启用动效隐藏 |
| `test_hideApp_withAnimationDisabled_shouldNotUseAnimation` | 禁用动效隐藏 |
| `test_unhideApp_withAnimationEnabled_shouldUseAnimation` | 启用动效显示 |
| `test_unhideApp_withAnimationDisabled_shouldNotUseAnimation` | 禁用动效显示 |
| `test_integration_animationSettingToggle` | 动效设置切换 |

---

## 📝 核心代码说明

### SettingsManager

```swift
final class SettingsManager {
    static let shared = SettingsManager()
    
    /// 是否启用动效
    var animationEnabled: Bool {
        get { userDefaults.bool(forKey: Keys.animationEnabled) }
        set { userDefaults.set(newValue, forKey: Keys.animationEnabled) }
    }
    
    /// 动效时长（秒）
    var animationDuration: TimeInterval { ... }
}
```

### AppWindowController 动效支持

```swift
func hideApp(_ app: NSRunningApplication?) -> Bool {
    if settings.animationEnabled {
        return hideAppWithAnimation(app)
    } else {
        return hideAppWithoutAnimation(app)
    }
}
```

### 设置界面

```swift
// 状态栏菜单
let animationItem = NSMenuItem(title: "启用动效", ...)
animationItem.state = SettingsManager.shared.animationEnabled ? .on : .off

// 设置窗口
PreferencesWindowController.showPreferences()
```

---

## 🐛 问题修复记录

### 问题 1: 首次点击先显示后隐藏

**解决方案**: 使用 `wasAlreadyFrontmost` 参数

### 问题 2: 隐藏后无法显示

**解决方案**: 使用 `wasHiddenByUser` 状态追踪

---

## ⚙️ 系统要求

### 权限

1. **辅助功能权限** (Accessibility)
2. **关闭 App Sandbox**

### 配置步骤

1. 在 Xcode 中: Target → Signing & Capabilities
2. 删除 "App Sandbox" capability
3. 首次运行时授权辅助功能权限

---

## 📚 参考资料

- [NSRunningApplication](https://developer.apple.com/documentation/appkit/nsrunningapplication)
- [NSWorkspace](https://developer.apple.com/documentation/appkit/nsworkspace)
- [UserDefaults](https://developer.apple.com/documentation/foundation/userdefaults)
