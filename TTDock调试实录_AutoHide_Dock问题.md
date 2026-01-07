# 调试实录：macOS Auto-Hide Dock 点击检测问题

> 一次关于 macOS Accessibility API、坐标系统和递归遍历的深度调试之旅

## 问题描述

TTDock 是一个为 macOS Dock 提供 Windows 11 风格点击切换功能的应用。核心功能是：点击 Dock 图标时，如果应用已在前台则隐藏它，而不是 macOS 默认的"什么都不做"。

**Bug**：当 Dock 设置为"自动隐藏"时，点击**其他 App** 的 Dock 图标无效，但点击 TTDock 自己的图标正常。

---

## 调试过程

### 第一阶段：初步分析（Frame 缓存问题）

**假设**：Dock Frame 被缓存了 5 秒，当 Dock 自动隐藏时缓存的是"隐藏状态"的 Frame（很小或在屏幕外），导致点击位置判断失败。

```swift
// 原代码：5秒缓存
func getDockFrame() -> CGRect {
    if Date().timeIntervalSince(lastFrameUpdate) < 5 && cachedDockFrame != .zero {
        return cachedDockFrame
    }
    // ...
}
```

**尝试的修复**：
1. 缩短缓存时间到 3 秒
2. 添加 `force` 参数强制刷新
3. 当点击在屏幕边缘时强制刷新 Frame

**结果**：❌ 失败

---

### 第二阶段：坐标系统问题

**发现**：用户修改了代码，把 `NSEvent.mouseLocation` 改成了 `event.locationInWindow`

```swift
// 错误的代码
let clickLocation = event.locationInWindow  // ❌ 全局监听中不可靠
let screenLocation = convertToScreenCoordinates(clickLocation)
```

**问题**：在全局事件监听中，`event.locationInWindow` 返回的是相对于某个窗口的坐标，而这个窗口可能是 nil 或不相关的窗口。

**修复**：

```swift
// 正确的代码
let mouseLocation = NSEvent.mouseLocation  // ✅ 总是返回屏幕绝对坐标
let screenLocation = CGPoint(
    x: mouseLocation.x,
    y: (NSScreen.main?.frame.height ?? 0) - mouseLocation.y
)
```

**结果**：❌ 仍然失败

---

### 第三阶段：Frame 返回无效尺寸

**关键日志**：

```
缓存Dock区域=(1440.0, 0.0, 0.0, 900.0)
```

**发现**：Dock 的宽度是 **0**！即使强制刷新，Accessibility API 仍返回无效尺寸。

**分析**：
- 当 Dock 自动隐藏时，Accessibility API 返回 `width=0`
- `estimateDockFrame()` 依赖 `visibleFrame` 和 `screenFrame` 的差值，但 Dock 隐藏时差值也是 0

**尝试**：添加 `isValidDockFrame()` 检查，无效时使用估算

```swift
private func isValidDockFrame(_ frame: CGRect) -> Bool {
    return frame.width > 10 && frame.height > 10
}
```

**结果**：❌ 仍然失败，因为估算也返回 0 宽度

---

### 🔥 突破点：Linus/Musk 第一性原理思维

用户提示："用 Linus 大师的思维方式"、"用 Musk 第一性原理分析"

**重新思考问题本质**：

> 我们的目标是"检测用户是否点击了 Dock 图标"，而不是"检测 Dock 在哪里"。

**新方案**：别检测 Frame 了，直接问 Dock "这个位置有没有图标"

```swift
func isPointInDock(_ point: CGPoint) -> Bool {
    // 如果点击不在屏幕边缘，肯定不是 Dock 点击
    if !isNearBottom && !isNearLeft && !isNearRight {
        return false
    }
    
    // 在边缘附近，直接问 Dock：这个位置有没有图标？
    if let _ = getAppBundleIdAtPoint(point) {
        return true
    }
    
    return false
}
```

**结果**：❌ 仍然失败，`getAppBundleIdAtPoint` 返回 nil

---

### 🔥🔥 最终突破：AXList 递归遍历

**关键调试输出**：

```
🔍 正在检查 1 个 Dock 子元素，目标点: (1406, 395)
   [0] AXList '' @ (1381,55) 49x815 -> ✅命中
   ⚠️ 没有元素包含该点
```

**发现**：Dock 只有 **1 个子元素** —— 一个 `AXList` 容器！

**Dock 的 Accessibility 层级结构**：

```
Dock Application
  └── AXList (容器)
        ├── AXDockItem (Finder)
        ├── AXDockItem (Safari)
        └── ...
```

我们只查询了第一层，但真正的图标在 AXList **里面**！

**最终修复**：递归遍历 Dock 元素树

```swift
private func findDockItemAtPoint(element: AXUIElement, point: CGPoint, depth: Int) -> String? {
    // 获取子元素
    guard let children = getChildren(element) else { return nil }
    
    for child in children {
        let role = getRole(child)
        
        // 如果是容器，递归搜索
        if role == "AXList" || role == "AXGroup" {
            if let found = findDockItemAtPoint(element: child, point: point, depth: depth + 1) {
                return found
            }
            continue
        }
        
        // 如果命中，返回 bundle ID
        if elementContains(child, point) {
            return getBundleId(child)
        }
    }
    
    return nil
}
```

**结果**：✅ 成功检测到 Dock 图标！

---

### 第四阶段：隐藏时闪烁问题

**新问题**：点击隐藏时，窗口会"闪"一下

**日志**：
```
📍 hideApp (有动效): Simulator → 失败
```

**原因**：
1. 用户点击 Dock 图标
2. macOS **先激活/显示**该 App（系统默认行为）
3. 我们的代码才运行，调用 `hide()`
4. 但 App 正在被激活，`hide()` 失败

**修复**：延迟隐藏

```swift
case .hide:
    // 延迟隐藏：等待 macOS 完成激活处理
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
        let result = windowController.hideApp(app)
        if !result {
            // 失败则重试
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                _ = windowController.hideApp(app)
            }
        }
    }
```

**结果**：✅ 完美隐藏，无闪烁

---

## 解决方案总结

| 问题 | 根因 | 解决方案 |
|------|------|----------|
| Frame 缓存过期 | 缓存时间太长 | 缩短缓存 + force 参数 |
| 坐标错误 | 使用 `event.locationInWindow` | 改用 `NSEvent.mouseLocation` |
| Frame 返回 0 | Auto-hide 时 API 不可靠 | 直接查询图标而非 Frame |
| 找不到图标 | 只查询第一层 | 递归遍历 AXList 子元素 |
| 隐藏闪烁 | 系统先激活再隐藏 | 延迟 0.15s 后隐藏 |

---

## 关键经验

### 1. 第一性原理思维

当陷入"修复 A → 发现 B → 修复 B → 发现 C"的循环时，退一步问：

> "我真正想解决的问题是什么？有没有完全不同的方法？"

Frame 检测不可靠？那就**别检测 Frame**，直接问 Dock "这里有图标吗"。

### 2. 调试输出是关键

```
🔍 正在检查 1 个 Dock 子元素
   [0] AXList '' @ (1381,55) 49x815 -> ✅命中
```

正是这行输出揭示了问题：**只有 1 个子元素**，而且是 `AXList` 容器。

### 3. 理解 API 的层级结构

macOS Accessibility API 的元素是**树状结构**：
- 不要假设目标元素在第一层
- 容器类型（AXList, AXGroup）需要递归遍历

### 4. 处理异步竞态

macOS Dock 点击有自己的处理逻辑，我们的代码是"旁观者"。要与系统行为协调：
- 等系统处理完再执行我们的操作
- 操作失败时考虑重试

---

## 代码变更文件

- [DockClickMonitor.swift](file:///Users/bestskip/Downloads/source/demos/TTDock/TTDock/DockClickMonitor.swift) - 核心检测逻辑重构
- [AppStateTracker.swift](file:///Users/bestskip/Downloads/source/demos/TTDock/TTDock/AppStateTracker.swift) - 延迟隐藏修复

---

*调试时间：约 40 分钟*
*关键转折点：用户提示"用 Linus/Musk 第一性原理思维"*
