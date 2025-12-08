//
//  AppDelegate.swift
//  TTDock
//
//  Created by x0s1n on 2025/12/08.
//
//  功能: 为所有 Dock 应用提供 Windows 11 风格的点击切换功能
//  - 点击 Dock 图标 → 如果应用隐藏，显示应用
//  - 点击 Dock 图标 → 如果应用在前台，隐藏应用
//  - 点击 Dock 图标 → 如果应用在后台，激活到前台
//

import Cocoa

@main
class AppDelegate: NSObject, NSApplicationDelegate {
    
    // MARK: - 属性
    
    /// TTDock 主服务
    private let dockService = TTDockService.shared
    
    /// 旧的窗口状态管理器（保留兼容）
    private(set) lazy var windowStateManager = WindowStateManager()
    
    // MARK: - 应用生命周期
    
    func applicationDidFinishLaunching(_ aNotification: Notification) {
        print("✅ TTDock 启动")
        
        // 检查辅助功能权限
        if !dockService.hasAccessibilityPermission() {
            print("⚠️ 需要辅助功能权限才能监听 Dock 点击")
            print("   请在「系统设置 → 隐私与安全性 → 辅助功能」中添加 TTDock")
            dockService.requestAccessibilityPermission()
        }
        
        // 启动服务
        dockService.start()
        
        // 打印状态
        dockService.printStatus()
    }

    func applicationWillTerminate(_ aNotification: Notification) {
        dockService.stop()
        print("👋 TTDock 已退出")
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
        return true
    }
    
    // MARK: - Dock 点击处理（TTDock 自己的图标）
    
    /// 处理 TTDock 自己的 Dock 图标点击
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        print("🔵 TTDock Dock 点击")
        
        // 切换 TTDock 自己的窗口
        windowStateManager.toggleMainWindow()
        
        return true
    }
    
    // MARK: - 菜单操作
    
    /// 切换 TTDock 窗口
    @IBAction func toggleWindowVisibility(_ sender: Any?) {
        windowStateManager.toggleMainWindow()
    }
    
    /// 打印服务状态
    @IBAction func printServiceStatus(_ sender: Any?) {
        dockService.printStatus()
    }
    
    /// 打印 Dock 应用列表
    @IBAction func printDockApps(_ sender: Any?) {
        let apps = dockService.getDockApps()
        print("📱 Dock 应用列表 (\(apps.count) 个):")
        for app in apps {
            let name = app.localizedName ?? "unknown"
            let bundleId = app.bundleIdentifier ?? "no-id"
            let isHidden = app.isHidden ? "🙈" : "👀"
            let isActive = app.isActive ? "✅" : "⬜"
            print("   \(isActive) \(isHidden) \(name) (\(bundleId))")
        }
    }
    
    /// 隐藏所有应用
    @IBAction func hideAllApps(_ sender: Any?) {
        dockService.hideAllApps()
    }
    
    /// 显示所有应用
    @IBAction func showAllApps(_ sender: Any?) {
        dockService.showAllApps()
    }
}
