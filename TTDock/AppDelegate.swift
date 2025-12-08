//
//  AppDelegate.swift
//  TTDock
//
//  Created by x0s1n on 2025/12/08.
//
//  功能: 实现类似 Windows 11 的 Dock 切换行为
//

import Cocoa

@main
class AppDelegate: NSObject, NSApplicationDelegate {
    
    // MARK: - 属性
    
    /// 窗口状态管理器
    private(set) lazy var windowStateManager = WindowStateManager()
    
    // MARK: - 应用生命周期
    
    func applicationDidFinishLaunching(_ aNotification: Notification) {
        print("✅ TTDock 启动完成")
    }

    func applicationWillTerminate(_ aNotification: Notification) {
        // 应用即将终止
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
        return true
    }
    
    // MARK: - Dock 点击处理 (核心功能)
    
    /// 处理 Dock 图标点击事件
    ///
    /// 当用户点击 Dock 中的应用图标时，系统会调用此方法。
    /// 注意：macOS 在调用此方法之前会自动 unhide 应用！
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        print("🔵 Dock 点击! hasVisibleWindows: \(flag)")
        
        windowStateManager.toggleMainWindow()
        
        // 返回 true 表示我们自己处理了重新打开事件
        return true
    }
    
    // MARK: - 菜单项支持
    
    @IBAction func toggleWindowVisibility(_ sender: Any?) {
        windowStateManager.toggleMainWindow()
    }
}
