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
│  └─────────────────────────────────────────────────────┘    │
│                                                              │
│  ┌─────────────────────────────────────────────────────┐    │
│  │              RunningAppsManager                      │    │
│  │  - getDockApps() / findApp()                         │    │
│  └─────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────┘
```

---

## 📁 文件结构

```
TTDock/
├── TTDock/
│   ├── AppDelegate.swift           # 应用入口
│   ├── WindowStateManager.swift    # TTDock 自身窗口管理
│   ├── RunningAppsManager.swift    # 运行应用管理
│   ├── AppWindowController.swift   # 应用窗口控制
│   ├── DockClickMonitor.swift      # Dock 点击监听
│   ├── AppStateTracker.swift       # 应用状态追踪
│   └── TTDockService.swift         # 主服务
├── TTDockTests/
│   ├── WindowStateManagerTests.swift
│   ├── RunningAppsManagerTests.swift
│   ├── AppWindowControllerTests.swift
│   ├── DockClickMonitorTests.swift
│   ├── AppStateTrackerTests.swift
│   └── IntegrationTests.swift
└── DEVELOPMENT.md
```

---

## 🧪 TDD 测试用例

### AppStateTracker 测试

| 测试方法 | 描述 |
|----------|------|
| `test_wasHiddenByUser_initially_shouldBeFalse` | 初始状态应为未隐藏 |
| `test_markAsHiddenByUser_shouldSetStateToTrue` | 标记隐藏后状态为 true |
| `test_clearHiddenState_shouldSetStateToFalse` | 清除标记后状态为 false |
| `test_stateTracking_shouldBeIndependentPerApp` | 不同应用状态独立 |
| `test_determineAction_whenWasHiddenByUser_shouldShow` | 被隐藏的应用应显示 |
| `test_determineAction_whenWasAlreadyFrontmost_shouldHide` | **前台应用应隐藏** |
| `test_determineAction_whenNotAlreadyFrontmost_shouldDoNothing` | **非前台应用无操作** |
| `test_performToggle_hideShowCycle` | 隐藏-显示循环 |
| `test_performToggle_firstClickOnNonFrontApp_shouldNotHide` | 首次点击非前台应用不隐藏 |

### DockClickMonitor 测试

| 测试方法 | 描述 |
|----------|------|
| `test_getDockProcess_shouldReturnDockApp` | 获取 Dock 进程 |
| `test_getDockFrame_shouldReturnValidFrame` | 获取 Dock 区域 |
| `test_isPointInDock_whenInDock_shouldReturnTrue` | 点击在 Dock 内 |
| `test_isPointInDock_whenOutsideDock_shouldReturnFalse` | 点击在 Dock 外 |
| `test_startMonitoring_withPermission_shouldStart` | 启动监听 |
| `test_clickHandler_shouldReceiveCorrectParameters` | 回调参数正确 |

### 集成测试

| 测试方法 | 描述 |
|----------|------|
| `test_scenario_windows11StyleToggle` | Windows 11 风格完整流程 |
| `test_scenario_firstClickOnBackgroundApp` | 首次点击后台应用场景 |

---

## 📝 核心代码说明

### DockClickMonitor.ClickHandler

```swift
/// 点击回调类型
/// - 参数1: bundleId - 被点击应用的 bundle identifier
/// - 参数2: wasAlreadyFrontmost - 点击前应用是否已在最前端
typealias ClickHandler = (String, Bool) -> Void
```

### AppStateTracker.determineAction

```swift
func determineAction(for app: NSRunningApplication, 
                     wasAlreadyFrontmost: Bool) -> AppToggleAction {
    
    // 1. 之前被用户隐藏 → 显示
    if wasHiddenByUser { return .show }
    
    // 2. 当前隐藏状态 → 显示
    if isHidden { return .show }
    
    // 3. 🔑 点击前就在前台 → 隐藏
    if wasAlreadyFrontmost { return .hide }
    
    // 4. 点击前不在前台 → 无操作（让 macOS 处理）
    return .none
}
```

---

## 🐛 问题修复记录

### 问题 1: 首次点击先显示后隐藏

**症状**: 点击一个可见但不在前台的应用时，先显示然后立即隐藏

**原因**: 
- macOS 先激活应用（显示）
- 我们的代码检测到应用现在是 frontmost
- 错误地执行了隐藏操作

**解决方案**:
- 在点击前记录 `frontAppBeforeClick`
- 传递 `wasAlreadyFrontmost` 参数
- 只有当 `wasAlreadyFrontmost == true` 时才隐藏

### 问题 2: 隐藏后无法显示

**症状**: 点击隐藏应用，再次点击无法显示

**原因**: 
- `NSApplication.hide()` 后 `isVisible` 仍为 true
- 检测逻辑错误

**解决方案**:
- 使用 `wasHiddenByUser` 状态追踪
- 优先检查我们自己的隐藏标记

---

## ⚙️ 系统要求

### 权限

1. **辅助功能权限** (Accessibility)
   - 监听全局鼠标事件
   - 检测 Dock 区域
   - 获取点击的应用

2. **关闭 App Sandbox**
   - 需要访问其他应用
   - 需要使用全局事件监听

### 配置步骤

1. 在 Xcode 中: Target → Signing & Capabilities
2. 删除 "App Sandbox" capability
3. 首次运行时授权辅助功能权限

---

## 📚 参考资料

- [NSRunningApplication](https://developer.apple.com/documentation/appkit/nsrunningapplication)
- [NSWorkspace](https://developer.apple.com/documentation/appkit/nsworkspace)
- [AXUIElement](https://developer.apple.com/documentation/applicationservices/axuielement)
- [NSEvent.addGlobalMonitorForEvents](https://developer.apple.com/documentation/appkit/nsevent/1535472-addglobalmonitorforevents)
