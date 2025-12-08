//
//  WindowStateManager.swift
//  TTDock
//
//  Created by TTDock on 2025/12/08.
//  TDD 阶段 2: 窗口状态管理器实现
//
//  功能说明:
//  实现类似 Windows 11 的 Dock 切换行为:
//  - 点击 Dock 图标时，如果窗口隐藏 → 显示窗口
//  - 点击 Dock 图标时，如果窗口可见且在前台 → 隐藏窗口
//  - 点击 Dock 图标时，如果窗口可见但在后台 → 将窗口带到前台
//

import Cocoa

// MARK: - 协议定义

/// 窗口提供者协议，用于依赖注入和测试
protocol WindowProviding {
    var windows: [NSWindow] { get }
    var mainWindow: NSWindow? { get }
    var keyWindow: NSWindow? { get }
    var isActive: Bool { get }
    
    func activate(ignoringOtherApps flag: Bool)
    func hide(_ sender: Any?)
}

// MARK: - NSApplication 扩展

/// 让 NSApplication 遵循 WindowProviding 协议
extension NSApplication: WindowProviding {}

// MARK: - 窗口状态管理器

/// 管理窗口显示/隐藏状态的核心类
final class WindowStateManager {
    
    // MARK: - 属性
    
    private let windowProvider: WindowProviding
    
    // MARK: - 初始化
    
    /// 初始化窗口状态管理器
    /// - Parameter windowProvider: 窗口提供者，默认为 NSApplication.shared
    init(windowProvider: WindowProviding? = nil) {
        self.windowProvider = windowProvider ?? NSApplication.shared
    }
    
    // MARK: - 公共方法
    
    /// 检查是否有任何可见窗口
    /// - Returns: 如果有可见窗口返回 true
    func isAnyWindowVisible() -> Bool {
        return windowProvider.windows.contains { window in
            return window.isVisible && !window.isMiniaturized
        }
    }
    
    /// 检查应用是否在前台
    /// - Returns: 如果应用在前台返回 true
    func isAppInForeground() -> Bool {
        return windowProvider.isActive && windowProvider.keyWindow != nil
    }
    
    /// 切换主窗口的显示状态 (核心功能)
    ///
    /// 行为逻辑:
    /// 1. 如果没有可见窗口 → 显示所有窗口
    /// 2. 如果有可见窗口且应用在前台 → 隐藏应用
    /// 3. 如果有可见窗口但应用在后台 → 激活应用到前台
    func toggleMainWindow() {
        let hasVisibleWindows = isAnyWindowVisible()
        let isInForeground = isAppInForeground()
        
        if !hasVisibleWindows {
            // 情况 1: 没有可见窗口，显示窗口
            showAllWindows()
        } else if isInForeground {
            // 情况 2: 窗口可见且在前台，隐藏应用
            hideAllWindows()
        } else {
            // 情况 3: 窗口可见但在后台，激活到前台
            bringToFront()
        }
    }
    
    /// 显示所有窗口
    func showAllWindows() {
        windowProvider.activate(ignoringOtherApps: true)
        
        // 如果有主窗口，使其成为 key window
        if let mainWindow = windowProvider.mainWindow {
            mainWindow.makeKeyAndOrderFront(nil)
        } else if let firstWindow = windowProvider.windows.first {
            // 如果没有主窗口，使用第一个窗口
            firstWindow.makeKeyAndOrderFront(nil)
        }
        
        // 显示其他窗口
        for window in windowProvider.windows where window != windowProvider.mainWindow {
            if !window.isVisible {
                window.orderFront(nil)
            }
        }
    }
    
    /// 隐藏所有窗口
    func hideAllWindows() {
        windowProvider.hide(nil)
    }
    
    /// 将应用带到前台
    func bringToFront() {
        windowProvider.activate(ignoringOtherApps: true)
        
        if let mainWindow = windowProvider.mainWindow {
            mainWindow.makeKeyAndOrderFront(nil)
        } else if let keyWindow = windowProvider.keyWindow {
            keyWindow.makeKeyAndOrderFront(nil)
        }
    }
}

