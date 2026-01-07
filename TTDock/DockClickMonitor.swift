//
//  DockClickMonitor.swift
//  TTDock
//
//  Created by TTDock on 2025/12/08.
//  阶段 3: Dock 点击监听器
//

import ApplicationServices
import Cocoa

// MARK: - Dock 点击监听器

/// 监听 Dock 点击事件的类
final class DockClickMonitor {
    // MARK: - 类型定义

    /// 点击回调：(bundleId, wasAlreadyFrontmost)
    typealias ClickHandler = (String, Bool) -> Void

    // MARK: - 属性

    private(set) var isMonitoring: Bool = false
    private var eventMonitor: Any?
    private var clickHandler: ClickHandler?
    private var permissionRetryTimer: Timer?
    private var cachedDockApp: NSRunningApplication?
    private var cachedDockFrame: CGRect = .zero
    private var lastFrameUpdate: Date = .distantPast

    /// 记录点击前的最前端应用
    private var frontAppBeforeClick: String?

    // MARK: - 初始化

    init() {
        _ = getDockProcess()
        _ = getDockFrame()
    }

    deinit {
        stopMonitoring()
    }

    // MARK: - 权限管理

    func hasAccessibilityPermission() -> Bool {
        return AXIsProcessTrusted()
    }

    func requestAccessibilityPermission() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        AXIsProcessTrustedWithOptions(options)
    }

    func hasInputMonitoringPermission() -> Bool {
        if #available(macOS 10.15, *) {
            return CGPreflightListenEventAccess()
        }
        return true
    }

    func requestInputMonitoringPermission() {
        if #available(macOS 10.15, *) {
            _ = CGRequestListenEventAccess()
        }
    }

    func hasRequiredPermissions() -> Bool {
        return hasAccessibilityPermission() && hasInputMonitoringPermission()
    }

    func requestRequiredPermissions() {
        requestAccessibilityPermission()
        requestInputMonitoringPermission()
    }

    // MARK: - 监听控制

    func startMonitoring(handler: @escaping ClickHandler) {
        guard !isMonitoring, permissionRetryTimer == nil else {
            print("⚠️ Dock 点击监听已在启动/运行中")
            return
        }

        clickHandler = handler
        ensureMonitoringStarted()
    }

    func stopMonitoring() {
        permissionRetryTimer?.invalidate()
        permissionRetryTimer = nil

        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }

        clickHandler = nil
        isMonitoring = false
        print("🛑 Dock 点击监听已停止")
    }

    private func ensureMonitoringStarted() {
        guard !isMonitoring else { return }

        let hasAX = hasAccessibilityPermission()
        let hasInput = hasInputMonitoringPermission()
        print("🔐 权限检查: AX=\(hasAX), Input=\(hasInput)")

        guard hasAX, hasInput else {
            print("⚠️ 需要权限才能监听 Dock 点击（辅助功能 + 输入监控）")
            requestRequiredPermissions()

            permissionRetryTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] timer in
                guard let self else {
                    timer.invalidate()
                    return
                }
                if self.hasRequiredPermissions() {
                    timer.invalidate()
                    self.permissionRetryTimer = nil
                    self.ensureMonitoringStarted()
                }
            }
            return
        }

        print("📝 正在创建全局事件监听器...")
        eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown]) { [weak self] event in
            self?.handleMouseDown(event)
        }

        if eventMonitor != nil {
            isMonitoring = true
            print("✅ Dock 点击监听已启动")
        } else {
            print("❌ 创建全局鼠标监听失败！")
            print("   可能原因:")
            print("   1. 缺少「输入监控」权限")
            print("   2. Hardened Runtime 限制")
            print("   3. 需要重启应用或注销/登录")
            requestInputMonitoringPermission()
        }
    }

    // MARK: - 事件处理

    private func handleMouseDown(_: NSEvent) {
        // 🔑 关键：在 macOS 处理点击之前，记录当前最前端应用
        frontAppBeforeClick = NSWorkspace.shared.frontmostApplication?.bundleIdentifier

        // ⚠️ 重要：全局事件监听中必须使用 NSEvent.mouseLocation
        // event.locationInWindow 在全局监听中不可靠（可能返回相对于其他窗口的坐标）
        let mouseLocation = NSEvent.mouseLocation

        // 转换为 Accessibility 坐标系 (左上角为原点)
        // NSEvent.mouseLocation 使用的是左下角为原点的坐标系
        let screenLocation = CGPoint(
            x: mouseLocation.x,
            y: (NSScreen.main?.frame.height ?? 0) - mouseLocation.y
        )

        // 🔍 调试：每次点击都输出位置信息
        let dockFrame = getDockFrame(force: false)
        print("🔍 点击检测: 鼠标位置=(\(Int(screenLocation.x)), \(Int(screenLocation.y))), 缓存Dock区域=\(dockFrame)")

        guard isPointInDock(screenLocation) else {
            return
        }

        print("\n🖱️ 检测到 Dock 区域点击")
        print("   点击前最前端应用: \(frontAppBeforeClick ?? "none")")

        // 尝试获取点击的应用
        if let bundleId = getAppBundleIdAtPoint(screenLocation) {
            print("   点击的应用: \(bundleId)")

            // 延迟执行，让 macOS 先处理点击
            let wasAlreadyFront = (bundleId == frontAppBeforeClick)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in
                self?.clickHandler?(bundleId, wasAlreadyFront)
            }
        } else {
            // 延迟检测
            let savedFrontApp = frontAppBeforeClick
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
                if let activeApp = NSWorkspace.shared.frontmostApplication,
                   let bundleId = activeApp.bundleIdentifier
                {
                    print("   点击的应用 (延迟检测): \(bundleId)")
                    let wasAlreadyFront = (bundleId == savedFrontApp)
                    self?.clickHandler?(bundleId, wasAlreadyFront)
                }
            }
        }
    }

    private func convertToScreenCoordinates(_ point: NSPoint) -> CGPoint {
        guard let screen = NSScreen.main else {
            return CGPoint(x: point.x, y: point.y)
        }
        let screenHeight = screen.frame.height
        return CGPoint(x: point.x, y: screenHeight - point.y)
    }

    // MARK: - Dock 检测

    func getDockProcess() -> NSRunningApplication? {
        if cachedDockApp == nil {
            cachedDockApp = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first
        }
        return cachedDockApp
    }

    private func getDockFrameViaAccessibility() -> CGRect? {
        guard let dockApp = getDockProcess() else { return nil }

        let dockElement = AXUIElementCreateApplication(dockApp.processIdentifier)

        var value: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(dockElement, kAXWindowsAttribute as CFString, &value)

        guard result == .success, let windows = value as? [AXUIElement], let dockWindow = windows.first else {
            return nil
        }

        var positionValue: CFTypeRef?
        var sizeValue: CFTypeRef?

        AXUIElementCopyAttributeValue(dockWindow, kAXPositionAttribute as CFString, &positionValue)
        AXUIElementCopyAttributeValue(dockWindow, kAXSizeAttribute as CFString, &sizeValue)

        var position = CGPoint.zero
        var size = CGSize.zero

        if let posValue = positionValue {
            AXValueGetValue(posValue as! AXValue, .cgPoint, &position)
        }
        if let szValue = sizeValue {
            AXValueGetValue(szValue as! AXValue, .cgSize, &size)
        }

        return CGRect(origin: position, size: size)
    }

    private func estimateDockFrame() -> CGRect {
        guard let screen = NSScreen.main else {
            return CGRect(x: 0, y: 0, width: 100, height: 70)
        }

        let screenFrame = screen.frame
        let visibleFrame = screen.visibleFrame

        let bottomGap = visibleFrame.minY - screenFrame.minY
        let leftGap = visibleFrame.minX - screenFrame.minX
        let rightGap = screenFrame.maxX - visibleFrame.maxX

        if bottomGap > leftGap && bottomGap > rightGap {
            return CGRect(
                x: screenFrame.minX,
                y: screenFrame.maxY - bottomGap,
                width: screenFrame.width,
                height: bottomGap
            )
        } else if leftGap > rightGap {
            return CGRect(
                x: screenFrame.minX,
                y: screenFrame.minY,
                width: leftGap,
                height: screenFrame.height
            )
        } else {
            return CGRect(
                x: screenFrame.maxX - rightGap,
                y: screenFrame.minY,
                width: rightGap,
                height: screenFrame.height
            )
        }
    }

    func getDockFrame(force: Bool = false) -> CGRect {
        // 使用缓存（如果有效且未过期）
        if !force && Date().timeIntervalSince(lastFrameUpdate) < 2 && isValidDockFrame(cachedDockFrame) {
            return cachedDockFrame
        }

        // 尝试通过 Accessibility API 获取
        if let frame = getDockFrameViaAccessibility(), isValidDockFrame(frame) {
            cachedDockFrame = frame
            lastFrameUpdate = Date()
            print("📐 Dock Frame (Accessibility): \(frame)")
            return frame
        }

        // Accessibility API 失败或返回无效尺寸，使用估算
        let estimated = estimateDockFrame()
        print("📐 Dock Frame (估算): \(estimated)")
        return estimated
    }

    /// 检查 Dock Frame 是否有效（宽度和高度都不为零）
    private func isValidDockFrame(_ frame: CGRect) -> Bool {
        return frame.width > 10 && frame.height > 10
    }

    /// 检测点击是否在 Dock 区域
    /// Linus 式简单粗暴：别检测 Frame 了，直接问 Dock "这个位置有没有图标"
    func isPointInDock(_ point: CGPoint) -> Bool {
        guard let screen = NSScreen.main else { return false }

        let screenWidth = screen.frame.width
        let screenHeight = screen.frame.height
        let edgeThreshold: CGFloat = 150 // 边缘检测阈值

        // 检查是否在屏幕边缘（Dock 可能在底部、左侧或右侧）
        // 使用的是 Accessibility 坐标系：左上角为原点
        // y 大 = 靠近底部, x 小 = 靠近左侧, x 大 = 靠近右侧
        let isNearBottom = point.y > (screenHeight - edgeThreshold)
        let isNearLeft = point.x < edgeThreshold
        let isNearRight = point.x > (screenWidth - edgeThreshold)

        if !isNearBottom && !isNearLeft && !isNearRight {
            // 不在任何边缘，肯定不是 Dock 点击
            return false
        }

        // 在边缘附近，直接问 Dock：这个位置有没有图标？
        // 这才是 Linus 式的解决方案：别猜 Frame，直接问源头
        if let _ = getAppBundleIdAtPoint(point) {
            print("✅ Dock 确认：该位置有应用图标")
            return true
        }

        // Dock 说没有图标，那就不是 Dock 点击
        return false
    }

    // MARK: - 应用检测

    func getAppBundleIdAtPoint(_ point: CGPoint) -> String? {
        guard let dockApp = getDockProcess() else {
            print("❌ 无法获取 Dock 进程")
            return nil
        }

        let dockElement = AXUIElementCreateApplication(dockApp.processIdentifier)

        // 递归搜索 Dock 元素树，找到包含点击位置的 App 图标
        return findDockItemAtPoint(element: dockElement, point: point, depth: 0)
    }

    /// 递归搜索 Dock 元素树
    private func findDockItemAtPoint(element: AXUIElement, point: CGPoint, depth: Int) -> String? {
        var childrenValue: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(element, kAXChildrenAttribute as CFString, &childrenValue)

        guard result == .success, let children = childrenValue as? [AXUIElement] else {
            return nil
        }

        let indent = String(repeating: "  ", count: depth)

        for child in children {
            var positionValue: CFTypeRef?
            var sizeValue: CFTypeRef?
            var roleValue: CFTypeRef?
            var titleValue: CFTypeRef?
            var urlValue: CFTypeRef?

            AXUIElementCopyAttributeValue(child, kAXPositionAttribute as CFString, &positionValue)
            AXUIElementCopyAttributeValue(child, kAXSizeAttribute as CFString, &sizeValue)
            AXUIElementCopyAttributeValue(child, kAXRoleAttribute as CFString, &roleValue)
            AXUIElementCopyAttributeValue(child, kAXTitleAttribute as CFString, &titleValue)
            AXUIElementCopyAttributeValue(child, "AXURL" as CFString, &urlValue)

            var position = CGPoint.zero
            var size = CGSize.zero

            if let posValue = positionValue {
                AXValueGetValue(posValue as! AXValue, .cgPoint, &position)
            }
            if let szValue = sizeValue {
                AXValueGetValue(szValue as! AXValue, .cgSize, &size)
            }

            let role = roleValue as? String ?? "unknown"
            let title = titleValue as? String ?? ""
            let elementFrame = CGRect(origin: position, size: size)
            let contains = elementFrame.contains(point)

            // 只打印有效元素
            if size.width > 0 && size.height > 0 && contains {
                print("\(indent)[\(role)] '\(title)' @ (\(Int(position.x)),\(Int(position.y))) \(Int(size.width))x\(Int(size.height)) ✅")
            }

            // 如果是容器类型 (AXList, AXGroup 等)，递归搜索子元素
            if role == "AXList" || role == "AXGroup" {
                if let found = findDockItemAtPoint(element: child, point: point, depth: depth + 1) {
                    return found
                }
                continue
            }

            // 如果包含点击位置，尝试获取 bundle ID
            if contains {
                // 方法1: 通过 AXURL
                if let url = urlValue as? URL {
                    if let bundleId = Bundle(url: url)?.bundleIdentifier {
                        print("\(indent)→ 通过 URL 获取: \(bundleId)")
                        return bundleId
                    }
                }

                // 方法2: 通过 Title 匹配运行中的 App
                if !title.isEmpty {
                    let apps = NSWorkspace.shared.runningApplications
                    if let app = apps.first(where: { $0.localizedName == title }) {
                        print("\(indent)→ 通过 Title 匹配: \(app.bundleIdentifier ?? "nil")")
                        return app.bundleIdentifier
                    }
                }

                // 方法3: 如果是 AXDockItem，尝试获取更多属性
                if role == "AXDockItem" {
                    // 尝试获取 subrole
                    var subroleValue: CFTypeRef?
                    AXUIElementCopyAttributeValue(child, kAXSubroleAttribute as CFString, &subroleValue)
                    let subrole = subroleValue as? String ?? ""
                    print("\(indent)   subrole: \(subrole)")

                    // 对于运行中的应用，可以通过 title 匹配
                    if !title.isEmpty {
                        // 再次尝试更宽松的匹配
                        let apps = NSWorkspace.shared.runningApplications
                        if let app = apps.first(where: {
                            $0.localizedName?.lowercased() == title.lowercased() ||
                                $0.bundleIdentifier?.contains(title.lowercased()) == true
                        }) {
                            print("\(indent)→ 通过宽松匹配: \(app.bundleIdentifier ?? "nil")")
                            return app.bundleIdentifier
                        }
                    }
                }
            }
        }

        return nil
    }
}
