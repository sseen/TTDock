//
//  DockClickMonitor.swift
//  TTDock
//
//  Created by TTDock on 2025/12/08.
//  阶段 3: Dock 点击监听器
//
//  功能: 监听 Dock 上的应用图标点击事件
//  技术: 使用 CGEventTap 监听全局鼠标事件 + Accessibility API 检测 Dock
//

import Cocoa
import ApplicationServices

// MARK: - Dock 点击监听器

/// 监听 Dock 点击事件的类
final class DockClickMonitor {
    
    // MARK: - 类型定义
    
    /// 点击回调类型
    typealias ClickHandler = (String) -> Void
    
    // MARK: - 属性
    
    /// 是否正在监听
    private(set) var isMonitoring: Bool = false
    
    /// 事件监听器
    private var eventMonitor: Any?
    
    /// 点击回调
    private var clickHandler: ClickHandler?
    
    /// Dock 进程缓存
    private var cachedDockApp: NSRunningApplication?
    
    /// Dock frame 缓存
    private var cachedDockFrame: CGRect = .zero
    private var lastFrameUpdate: Date = .distantPast
    
    // MARK: - 初始化
    
    init() {
        // 预加载 Dock 信息
        _ = getDockProcess()
        _ = getDockFrame()
    }
    
    deinit {
        stopMonitoring()
    }
    
    // MARK: - 权限管理
    
    /// 检查是否有辅助功能权限
    func hasAccessibilityPermission() -> Bool {
        return AXIsProcessTrusted()
    }
    
    /// 请求辅助功能权限
    func requestAccessibilityPermission() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        AXIsProcessTrustedWithOptions(options)
    }
    
    // MARK: - 监听控制
    
    /// 开始监听 Dock 点击
    /// - Parameter handler: 点击回调，参数为被点击应用的 bundle ID
    func startMonitoring(handler: @escaping ClickHandler) {
        guard !isMonitoring else {
            print("⚠️ 已经在监听中")
            return
        }
        
        guard hasAccessibilityPermission() else {
            print("⚠️ 需要辅助功能权限")
            requestAccessibilityPermission()
            return
        }
        
        self.clickHandler = handler
        
        // 使用 NSEvent 全局监听器监听鼠标点击
        eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown]) { [weak self] event in
            self?.handleMouseClick(event)
        }
        
        isMonitoring = true
        print("✅ Dock 点击监听已启动")
    }
    
    /// 停止监听
    func stopMonitoring() {
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
        
        clickHandler = nil
        isMonitoring = false
        print("🛑 Dock 点击监听已停止")
    }
    
    // MARK: - 事件处理
    
    /// 处理鼠标点击事件
    private func handleMouseClick(_ event: NSEvent) {
        let clickLocation = event.locationInWindow
        
        // 转换为屏幕坐标
        let screenLocation = convertToScreenCoordinates(clickLocation)
        
        // 检查是否点击在 Dock 区域
        guard isPointInDock(screenLocation) else {
            return
        }
        
        print("📍 检测到 Dock 区域点击: \(screenLocation)")
        
        // 获取点击的应用
        if let bundleId = getAppBundleIdAtPoint(screenLocation) {
            print("📍 点击的应用: \(bundleId)")
            clickHandler?(bundleId)
        } else {
            // 尝试通过延迟检测获取刚激活的应用
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
                if let activeApp = NSWorkspace.shared.frontmostApplication,
                   let bundleId = activeApp.bundleIdentifier {
                    print("📍 延迟检测到激活的应用: \(bundleId)")
                    self?.clickHandler?(bundleId)
                }
            }
        }
    }
    
    /// 转换为屏幕坐标
    private func convertToScreenCoordinates(_ point: NSPoint) -> CGPoint {
        // NSEvent 的坐标原点在左下角，需要转换
        guard let screen = NSScreen.main else {
            return CGPoint(x: point.x, y: point.y)
        }
        
        let screenHeight = screen.frame.height
        return CGPoint(x: point.x, y: screenHeight - point.y)
    }
    
    // MARK: - Dock 检测
    
    /// 获取 Dock 进程
    func getDockProcess() -> NSRunningApplication? {
        if cachedDockApp == nil {
            cachedDockApp = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first
        }
        return cachedDockApp
    }
    
    /// 获取 Dock 的位置和大小
    func getDockFrame() -> CGRect {
        // 缓存 5 秒
        if Date().timeIntervalSince(lastFrameUpdate) < 5 && cachedDockFrame != .zero {
            return cachedDockFrame
        }
        
        // 尝试通过 Accessibility API 获取 Dock frame
        if let frame = getDockFrameViaAccessibility() {
            cachedDockFrame = frame
            lastFrameUpdate = Date()
            return frame
        }
        
        // 备选方案：根据屏幕估算 Dock 位置
        return estimateDockFrame()
    }
    
    /// 通过 Accessibility API 获取 Dock frame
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
    
    /// 估算 Dock 位置（备选方案）
    private func estimateDockFrame() -> CGRect {
        guard let screen = NSScreen.main else {
            return CGRect(x: 0, y: 0, width: 100, height: 70)
        }
        
        let screenFrame = screen.frame
        let visibleFrame = screen.visibleFrame
        
        // 检测 Dock 位置（底部、左侧、右侧）
        let bottomGap = visibleFrame.minY - screenFrame.minY
        let leftGap = visibleFrame.minX - screenFrame.minX
        let rightGap = screenFrame.maxX - visibleFrame.maxX
        
        if bottomGap > leftGap && bottomGap > rightGap {
            // Dock 在底部
            return CGRect(
                x: screenFrame.minX,
                y: screenFrame.maxY - bottomGap,
                width: screenFrame.width,
                height: bottomGap
            )
        } else if leftGap > rightGap {
            // Dock 在左侧
            return CGRect(
                x: screenFrame.minX,
                y: screenFrame.minY,
                width: leftGap,
                height: screenFrame.height
            )
        } else {
            // Dock 在右侧
            return CGRect(
                x: screenFrame.maxX - rightGap,
                y: screenFrame.minY,
                width: rightGap,
                height: screenFrame.height
            )
        }
    }
    
    /// 检测点是否在 Dock 区域内
    func isPointInDock(_ point: CGPoint) -> Bool {
        let dockFrame = getDockFrame()
        // 扩大检测范围，增加容错
        let expandedFrame = dockFrame.insetBy(dx: -10, dy: -10)
        return expandedFrame.contains(point)
    }
    
    // MARK: - 应用检测
    
    /// 通过点击位置获取应用的 bundle ID
    func getAppBundleIdAtPoint(_ point: CGPoint) -> String? {
        guard let dockApp = getDockProcess() else { return nil }
        
        let dockElement = AXUIElementCreateApplication(dockApp.processIdentifier)
        
        // 获取 Dock 的子元素
        var value: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(dockElement, kAXChildrenAttribute as CFString, &value)
        
        guard result == .success, let children = value as? [AXUIElement] else {
            return nil
        }
        
        // 查找包含点击位置的元素
        for child in children {
            var positionValue: CFTypeRef?
            var sizeValue: CFTypeRef?
            
            AXUIElementCopyAttributeValue(child, kAXPositionAttribute as CFString, &positionValue)
            AXUIElementCopyAttributeValue(child, kAXSizeAttribute as CFString, &sizeValue)
            
            var position = CGPoint.zero
            var size = CGSize.zero
            
            if let posValue = positionValue {
                AXValueGetValue(posValue as! AXValue, .cgPoint, &position)
            }
            if let szValue = sizeValue {
                AXValueGetValue(szValue as! AXValue, .cgSize, &size)
            }
            
            let elementFrame = CGRect(origin: position, size: size)
            
            if elementFrame.contains(point) {
                // 获取元素的 URL 或标题
                var urlValue: CFTypeRef?
                AXUIElementCopyAttributeValue(child, "AXURL" as CFString, &urlValue)
                
                if let url = urlValue as? URL {
                    // 从 URL 解析 bundle ID
                    return Bundle(url: url)?.bundleIdentifier
                }
                
                // 备选：获取标题
                var titleValue: CFTypeRef?
                AXUIElementCopyAttributeValue(child, kAXTitleAttribute as CFString, &titleValue)
                
                if let title = titleValue as? String {
                    // 通过标题查找应用
                    let apps = NSWorkspace.shared.runningApplications
                    if let app = apps.first(where: { $0.localizedName == title }) {
                        return app.bundleIdentifier
                    }
                }
            }
        }
        
        return nil
    }
}

