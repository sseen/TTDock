//
//  WindowStateManager.swift
//  TTDock
//
//  Created by TTDock on 2025/12/08.
//
//  实现类似 Windows 11 的 Dock 切换行为:
//  - 点击 Dock 图标时，如果窗口隐藏 → 显示窗口
//  - 点击 Dock 图标时，如果窗口可见且在前台 → 隐藏窗口
//  - 点击 Dock 图标时，如果窗口可见但在后台 → 将窗口带到前台
//

import Cocoa

// MARK: - 协议定义

protocol WindowProviding: AnyObject {
    var windows: [NSWindow] { get }
    var mainWindow: NSWindow? { get }
    var keyWindow: NSWindow? { get }
    var isActive: Bool { get }
    var isHidden: Bool { get }

    func activate(ignoringOtherApps flag: Bool)
    func hide(_ sender: Any?)
    func unhide(_ sender: Any?)
}

extension NSApplication: WindowProviding {}

// MARK: - 窗口状态管理器

final class WindowStateManager {
    private let windowProvider: WindowProviding

    /// 追踪上一次操作是否是隐藏
    /// 这是关键：因为 macOS 在调用 applicationShouldHandleReopen 之前
    /// 会自动 unhide 应用，所以我们需要自己追踪状态
    private var wasHiddenByUser: Bool = false

    /// 追踪应用是否在点击前处于非活跃状态
    /// 这是关键：macOS 在调用 applicationShouldHandleReopen 之前会先激活应用
    /// 所以我们需要监听激活状态变化来判断是否是从其他app切换回来
    private var wasInactiveBeforeActivation: Bool = true

    /// 上次激活事件的时间戳，用于判断是否是刚刚激活
    private var lastActivationTime: Date = .distantPast

    init(windowProvider: WindowProviding? = nil) {
        self.windowProvider = windowProvider ?? NSApplication.shared

        // 监听应用激活状态变化
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(applicationDidBecomeActive),
            name: NSApplication.didBecomeActiveNotification,
            object: nil
        )

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(applicationDidResignActive),
            name: NSApplication.didResignActiveNotification,
            object: nil
        )
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - 激活状态监听

    @objc private func applicationDidBecomeActive(_: Notification) {
        // 记录从非活跃变成活跃的时间
        if wasInactiveBeforeActivation {
            lastActivationTime = Date()
            print("📍 应用激活 (从非活跃状态)")
        }
    }

    @objc private func applicationDidResignActive(_: Notification) {
        // 应用失去焦点，标记为非活跃
        wasInactiveBeforeActivation = true
        print("📍 应用失活")
    }

    // MARK: - 核心切换逻辑

    func toggleMainWindow() {
        print("📍 toggleMainWindow")
        print("   wasHiddenByUser: \(wasHiddenByUser)")
        print("   wasInactiveBeforeActivation: \(wasInactiveBeforeActivation)")
        print("   isHidden: \(windowProvider.isHidden)")
        print("   isActive: \(windowProvider.isActive)")

        // 🔑 关键检查：如果应用是刚刚从其他app切换回来的（100ms内被激活），
        // 则总是显示窗口而不是隐藏，因为用户的意图是切换到这个app
        let timeSinceActivation = Date().timeIntervalSince(lastActivationTime)
        let isJustActivated = timeSinceActivation < 0.1 // 100ms 阈值
        print("   timeSinceActivation: \(timeSinceActivation)s, isJustActivated: \(isJustActivated)")

        if isJustActivated, wasInactiveBeforeActivation {
            print("   → 分支: 刚从其他app切换回来, 显示窗口")
            wasInactiveBeforeActivation = false // 重置标志
            wasHiddenByUser = false
            showAllWindows()
            return
        }

        // 重置标志（如果已经过了激活时间窗口）
        wasInactiveBeforeActivation = false

        // 情况 1: 上一次是用户隐藏的，现在需要显示
        if wasHiddenByUser {
            print("   → 分支: wasHiddenByUser = true, 显示窗口")
            wasHiddenByUser = false
            showAllWindows()
            return
        }

        // 情况 2: 应用当前被隐藏（可能是系统隐藏的）
        if windowProvider.isHidden {
            print("   → 分支: isHidden = true, 显示窗口")
            showAllWindows()
            return
        }

        // 情况 3: 检查是否有可见窗口
        let hasVisibleWindows = windowProvider.windows.contains { window in
            window.isVisible && !window.isMiniaturized
        }

        print("   hasVisibleWindows: \(hasVisibleWindows)")

        if !hasVisibleWindows {
            // 情况 3a: 没有可见窗口，显示
            print("   → 分支: 没有可见窗口, 显示")
            showAllWindows()
            return
        }

        // 情况 4: 有可见窗口，检查是否在前台
        let isInForeground = windowProvider.isActive
        print("   isInForeground: \(isInForeground)")

        if isInForeground {
            // 情况 4a: 在前台，隐藏
            print("   → 分支: 在前台, 隐藏")
            wasHiddenByUser = true // 标记：用户主动隐藏
            hideAllWindows()
        } else {
            // 情况 4b: 在后台，激活
            print("   → 分支: 在后台, 激活")
            bringToFront()
        }
    }

    func showAllWindows() {
        print("   执行: showAllWindows")

        // 取消隐藏状态
        windowProvider.unhide(nil)

        // 激活应用
        windowProvider.activate(ignoringOtherApps: true)

        // 显示主窗口
        if let mainWindow = windowProvider.mainWindow {
            mainWindow.makeKeyAndOrderFront(nil)
        } else if let firstWindow = windowProvider.windows.first(where: { !($0 is NSPanel) }) {
            firstWindow.makeKeyAndOrderFront(nil)
        }
    }

    func hideAllWindows() {
        print("   执行: hideAllWindows")
        windowProvider.hide(nil)
    }

    func bringToFront() {
        print("   执行: bringToFront")

        windowProvider.unhide(nil)
        windowProvider.activate(ignoringOtherApps: true)

        if let mainWindow = windowProvider.mainWindow {
            mainWindow.makeKeyAndOrderFront(nil)
        } else if let keyWindow = windowProvider.keyWindow {
            keyWindow.makeKeyAndOrderFront(nil)
        } else if let firstWindow = windowProvider.windows.first(where: { !($0 is NSPanel) }) {
            firstWindow.makeKeyAndOrderFront(nil)
        }
    }

    // MARK: - 状态查询（用于测试）

    func isAnyWindowVisible() -> Bool {
        if windowProvider.isHidden { return false }
        return windowProvider.windows.contains { window in
            window.isVisible && !window.isMiniaturized
        }
    }

    func isAppInForeground() -> Bool {
        if windowProvider.isHidden { return false }
        return windowProvider.isActive && windowProvider.keyWindow != nil
    }
}
