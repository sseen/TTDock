# TTDock 开发路线图

## 🎯 目标

将 TTDock 扩展为系统级工具，为 **所有 Dock 上的应用** 提供 Windows 11 风格的点击切换功能：
- 点击 Dock 图标 → 如果应用隐藏，显示应用
- 点击 Dock 图标 → 如果应用在前台，隐藏应用
- 点击 Dock 图标 → 如果应用在后台，激活到前台

---

## 📋 技术方案

### 核心技术栈

| 技术 | 用途 |
|------|------|
| `NSWorkspace` | 获取运行中的应用列表 |
| `NSRunningApplication` | 控制应用的隐藏/显示/激活 |
| `CGEventTap` | 监听全局鼠标点击事件 |
| `AXUIElement` (Accessibility API) | 检测点击位置是否在 Dock 上 |
| `NSEvent.addGlobalMonitorForEvents` | 备选：全局事件监听 |

### 系统权限需求

```
1. 辅助功能权限 (Accessibility)
   - 用于监听全局事件
   - 用于检测 Dock 点击
   
2. 关闭 App Sandbox
   - 需要访问其他应用
   - 需要使用 CGEventTap
```

---

## 🗺️ 开发阶段

### 阶段 0: 需求分析与技术调研 ✅

**目标**: 确定技术方案可行性

**交付物**:
- [x] 技术方案文档
- [x] 开发路线图

---

### 阶段 1: 获取运行中应用列表

**目标**: 使用 NSWorkspace 获取并管理运行中的应用

**TDD 测试用例**:
```swift
func test_getRunningApps_shouldReturnNonEmptyList()
func test_getRunningApps_shouldExcludeBackgroundApps()
func test_getRunningApps_shouldIncludeRegularApps()
func test_findApp_byBundleIdentifier_shouldReturnCorrectApp()
```

**实现**:
- `RunningAppsManager` 类
- 获取 Dock 上显示的应用（排除后台进程）
- 应用查找功能

**文件**:
- `TTDock/RunningAppsManager.swift`
- `TTDockTests/RunningAppsManagerTests.swift`

---

### 阶段 2: 实现应用窗口控制

**目标**: 控制任意应用的隐藏/显示/激活

**TDD 测试用例**:
```swift
func test_hideApp_shouldCallHide()
func test_unhideApp_shouldCallUnhide()
func test_activateApp_shouldBringToFront()
func test_isAppHidden_shouldReturnCorrectState()
func test_isAppActive_shouldReturnCorrectState()
```

**实现**:
- `AppWindowController` 类
- 使用 `NSRunningApplication` API
- 状态查询与控制

**文件**:
- `TTDock/AppWindowController.swift`
- `TTDockTests/AppWindowControllerTests.swift`

---

### 阶段 3: 监听 Dock 点击事件

**目标**: 检测用户何时点击了 Dock 上的应用图标

**技术方案**:
```
方案 A: CGEventTap + 坐标检测
  - 监听全局鼠标点击
  - 检测点击坐标是否在 Dock 区域
  - 确定点击的是哪个应用图标

方案 B: NSEvent.addGlobalMonitorForEvents
  - 更简单，但功能有限
  - 可能无法拦截事件

方案 C: Accessibility API (AXUIElement)
  - 直接监听 Dock 的 UI 元素
  - 最精确但最复杂
```

**TDD 测试用例**:
```swift
func test_isDockArea_whenClickInDock_shouldReturnTrue()
func test_isDockArea_whenClickOutsideDock_shouldReturnFalse()
func test_getClickedAppBundleId_shouldReturnCorrectId()
```

**实现**:
- `DockClickMonitor` 类
- Dock 区域检测
- 点击应用识别

**文件**:
- `TTDock/DockClickMonitor.swift`
- `TTDockTests/DockClickMonitorTests.swift`

---

### 阶段 4: 状态追踪与切换逻辑

**目标**: 为每个应用追踪状态，实现切换逻辑

**TDD 测试用例**:
```swift
func test_toggleApp_whenHidden_shouldShow()
func test_toggleApp_whenVisibleAndFront_shouldHide()
func test_toggleApp_whenVisibleButNotFront_shouldActivate()
func test_stateTracking_shouldRememberLastAction()
```

**实现**:
- `AppStateTracker` 类
- 为每个应用维护 `wasHiddenByUser` 状态
- 切换逻辑

**文件**:
- `TTDock/AppStateTracker.swift`
- `TTDockTests/AppStateTrackerTests.swift`

---

### 阶段 5: 集成测试与完善

**目标**: 整合所有组件，端到端测试

**测试场景**:
1. 点击 Finder 图标 - 显示/隐藏 Finder
2. 点击 Safari 图标 - 显示/隐藏 Safari
3. 快速连续点击 - 正确切换
4. 多应用交替操作 - 状态正确

**实现**:
- 组件集成
- 错误处理
- 用户设置界面（可选）

---

## 📁 最终文件结构

```
TTDock/
├── TTDock/
│   ├── AppDelegate.swift              # 应用入口
│   ├── RunningAppsManager.swift       # 阶段 1: 运行应用管理
│   ├── AppWindowController.swift      # 阶段 2: 窗口控制
│   ├── DockClickMonitor.swift         # 阶段 3: Dock 点击监听
│   ├── AppStateTracker.swift          # 阶段 4: 状态追踪
│   └── TTDockService.swift            # 阶段 5: 服务集成
├── TTDockTests/
│   ├── RunningAppsManagerTests.swift
│   ├── AppWindowControllerTests.swift
│   ├── DockClickMonitorTests.swift
│   ├── AppStateTrackerTests.swift
│   └── IntegrationTests.swift
└── ROADMAP.md
```

---

## ⚠️ 注意事项

### 1. 权限配置

需要在 `Info.plist` 或 Entitlements 中配置：

```xml
<!-- 关闭沙盒 -->
<key>com.apple.security.app-sandbox</key>
<false/>

<!-- 或保留沙盒但添加权限 -->
<key>com.apple.security.temporary-exception.apple-events</key>
<array>
    <string>com.apple.systemevents</string>
</array>
```

### 2. 辅助功能权限

应用首次运行时需要请求辅助功能权限：
- 系统偏好设置 → 隐私与安全性 → 辅助功能 → 添加 TTDock

### 3. 系统限制

某些系统应用可能无法控制（如系统偏好设置在某些模式下）

---

## 🚀 开始开发

准备好后，我们将从 **阶段 1** 开始，使用 TDD 方式逐步实现。




