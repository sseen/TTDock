//
//  DockClickMonitor.swift
//  TTDock
//
//  Created by TTDock on 2025/12/08.
//  阶段 3: Dock 点击监听器
//
//  功能: 监听 Dock 上的应用图标点击事件
//

import Cocoa
import ApplicationServices

// MARK: - Dock 点击监听器

/// 监听 Dock 点击事件的类
final class DockClickMonitor {
    
    // MARK: - 类型定义
    
    typealias ClickHandler = (String) -> Void
    
    // MARK: - 属性
    
    private(set) var isMonitoring: Bool = false
    private var eventMonitor: Any?
    private var clickHandler: ClickHandler?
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
    
    // MARK: - 监听控制
    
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
        
        // 监听鼠标按下事件
        eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown]) { [weak self] event in
            self?.handleMouseDown(event)
        }
        
        isMonitoring = true
        print("✅ Dock 点击监听已启动")
    }
    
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
    
    private func handleMouseDown(_ event: NSEvent) {
        // 记录点击前的最前端应用
        frontAppBeforeClick = NSWorkspace.shared.frontmostApplication?.bundleIdentifier
        
        let clickLocation = event.locationInWindow
        let screenLocation = convertToScreenCoordinates(clickLocation)
        
        // 检查是否点击在 Dock 区域
        guard isPointInDock(screenLocation) else {
            return
        }
        
        print("\n🖱️ 检测到 Dock 区域点击")
        print("   点击前最前端应用: \(frontAppBeforeClick ?? "none")")
        
        // 尝试获取点击的应用
        if let bundleId = getAppBundleIdAtPoint(screenLocation) {
            print("   点击的应用 (坐标检测): \(bundleId)")
            
            // 关键：延迟执行，让 macOS 先处理点击
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in
                self?.processClick(bundleId: bundleId)
            }
        } else {
            // 通过延迟检测获取被激活的应用
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
                if let activeApp = NSWorkspace.shared.frontmostApplication,
                   let bundleId = activeApp.bundleIdentifier {
                    print("   点击的应用 (延迟检测): \(bundleId)")
                    self?.processClick(bundleId: bundleId)
                }
            }
        }
    }
    
    /// 处理点击
    private func processClick(bundleId: String) {
        // 检查是否是点击了之前已经在前台的应用
        // 如果是，说明用户想要隐藏它
        let wasAlreadyFront = (bundleId == frontAppBeforeClick)
        
        print("   处理点击: \(bundleId)")
        print("   之前就在前台: \(wasAlreadyFront)")
        
        clickHandler?(bundleId)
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
    
    func getDockFrame() -> CGRect {
        if Date().timeIntervalSince(lastFrameUpdate) < 5 && cachedDockFrame != .zero {
            return cachedDockFrame
        }
        
        if let frame = getDockFrameViaAccessibility() {
            cachedDockFrame = frame
            lastFrameUpdate = Date()
            return frame
        }
        
        return estimateDockFrame()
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
    
    func isPointInDock(_ point: CGPoint) -> Bool {
        let dockFrame = getDockFrame()
        let expandedFrame = dockFrame.insetBy(dx: -10, dy: -10)
        return expandedFrame.contains(point)
    }
    
    // MARK: - 应用检测
    
    func getAppBundleIdAtPoint(_ point: CGPoint) -> String? {
        guard let dockApp = getDockProcess() else { return nil }
        
        let dockElement = AXUIElementCreateApplication(dockApp.processIdentifier)
        
        var value: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(dockElement, kAXChildrenAttribute as CFString, &value)
        
        guard result == .success, let children = value as? [AXUIElement] else {
            return nil
        }
        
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
                var urlValue: CFTypeRef?
                AXUIElementCopyAttributeValue(child, "AXURL" as CFString, &urlValue)
                
                if let url = urlValue as? URL {
                    return Bundle(url: url)?.bundleIdentifier
                }
                
                var titleValue: CFTypeRef?
                AXUIElementCopyAttributeValue(child, kAXTitleAttribute as CFString, &titleValue)
                
                if let title = titleValue as? String {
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
