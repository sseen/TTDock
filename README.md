# TTDock

为 macOS Dock 上的所有应用提供 **Windows 11 风格** 的点击切换功能。

## ✨ 功能

| 当前状态 | 用户操作 | 结果 |
|----------|----------|------|
| 应用隐藏 | 点击 Dock 图标 | 🔼 显示应用 |
| 应用可见，在前台 | 点击 Dock 图标 | 🔽 隐藏应用 |
| 应用可见，在后台 | 点击 Dock 图标 | 🔼 激活到前台 |

## 🚀 安装

### 系统要求

- macOS 12.0 或更高版本
- Xcode 14.0 或更高版本

### 构建步骤

1. 克隆仓库
```bash
git clone https://github.com/yourusername/TTDock.git
cd TTDock
```

2. 打开 Xcode 项目
```bash
open TTDock.xcodeproj
```

3. 配置签名
   - 在 Xcode 中选择你的开发团队
   - 更新 Bundle Identifier（如需要）

4. 构建并运行
   - 按 `Cmd + R` 运行

## ⚙️ 权限配置

TTDock 需要 **辅助功能权限** 才能监听 Dock 点击事件：

1. 首次运行时会弹出权限请求
2. 或手动添加：
   - 打开「系统设置」
   - 进入「隐私与安全性」→「辅助功能」
   - 点击「+」添加 TTDock
   - 确保 TTDock 的开关已打开

## 📁 项目结构

```
TTDock/
├── TTDock/
│   ├── AppDelegate.swift           # 应用入口
│   ├── WindowStateManager.swift    # 窗口状态管理（TTDock 自身）
│   ├── RunningAppsManager.swift    # 运行应用管理
│   ├── AppWindowController.swift   # 应用窗口控制
│   ├── DockClickMonitor.swift      # Dock 点击监听
│   ├── AppStateTracker.swift       # 应用状态追踪
│   └── TTDockService.swift         # 主服务（整合所有组件）
├── TTDockTests/
│   ├── WindowStateManagerTests.swift
│   ├── RunningAppsManagerTests.swift
│   ├── AppWindowControllerTests.swift
│   ├── DockClickMonitorTests.swift
│   ├── AppStateTrackerTests.swift
│   └── IntegrationTests.swift
└── README.md
```

## 🏗️ 架构

```
┌─────────────────────────────────────────────────────────────┐
│                      TTDockService                          │
│                     (主服务，单例)                            │
├─────────────────────────────────────────────────────────────┤
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────────────┐  │
│  │ DockClick   │  │ AppState    │  │ AppWindow           │  │
│  │ Monitor     │→ │ Tracker     │→ │ Controller          │  │
│  │ (监听点击)   │  │ (状态追踪)   │  │ (控制窗口)           │  │
│  └─────────────┘  └─────────────┘  └─────────────────────┘  │
│          ↑                                                   │
│  ┌─────────────────────────────────────────────────────┐    │
│  │              RunningAppsManager                      │    │
│  │              (获取运行中应用)                          │    │
│  └─────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────┘
```

## 🧪 测试

运行测试：
```bash
# 在 Xcode 中
Cmd + U

# 或使用命令行
xcodebuild test -project TTDock.xcodeproj -scheme TTDock -destination 'platform=macOS'
```

## 📝 开发文档

详细的开发路线图和技术文档请参阅 [ROADMAP.md](ROADMAP.md)。

## ⚠️ 注意事项

1. **App Sandbox 已禁用**
   - TTDock 需要监听全局事件，因此禁用了 App Sandbox
   - 这意味着无法上架 Mac App Store

2. **系统应用限制**
   - 某些系统应用（如 Finder）在特定情况下可能无法隐藏

3. **辅助功能权限**
   - 没有此权限，TTDock 无法监听 Dock 点击
   - 授权后需要重启 TTDock

## 📄 许可证

MIT License

## 🙏 致谢

灵感来自 Windows 11 的任务栏切换行为。




