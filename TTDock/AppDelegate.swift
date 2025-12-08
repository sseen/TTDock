//
//  AppDelegate.swift
//  TTDock
//
//  Created by x0s1n on 2025/12/08.
//
//  功能: 实现类似 Windows 11 的 Dock 切换行为
//  - 点击 Dock 图标时，如果窗口隐藏 → 显示窗口
//  - 点击 Dock 图标时，如果窗口可见且在前台 → 隐藏窗口
//  - 点击 Dock 图标时，如果窗口可见但在后台 → 将窗口带到前台
//

import Cocoa

@main
class AppDelegate: NSObject, NSApplicationDelegate {
    
    // MARK: - 属性
    
    /// 窗口状态管理器
    private(set) lazy var windowStateManager = WindowStateManager()
    
    // MARK: - 应用生命周期
    
    func applicationDidFinishLaunching(_ aNotification: Notification) {
        // 应用启动完成
        print("TTDock 启动完成")
    }

    func applicationWillTerminate(_ aNotification: Notification) {
        // 应用即将终止
        print("TTDock 即将终止")
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
        return true
    }
    
    // MARK: - Dock 点击处理 (核心功能)
    
    /// 处理 Dock 图标点击事件
    ///
    /// 当用户点击 Dock 中的应用图标时，系统会调用此方法。
    /// 我们在这里实现 Windows 11 风格的切换行为。
    ///
    /// - Parameters:
    ///   - sender: 发送事件的 NSApplication
    ///   - flag: 是否有可见窗口
    /// - Returns: 返回 true 表示我们处理了此事件，系统不需要执行默认行为
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        // 调用窗口状态管理器执行切换逻辑
        windowStateManager.toggleMainWindow()
        
        // 返回 true 表示我们自己处理了重新打开事件
        // 系统不会执行默认的窗口恢复行为
        return true
    }
    
    // MARK: - 可选: 支持从菜单栏切换
    
    /// 通过菜单项或快捷键切换窗口状态
    @IBAction func toggleWindowVisibility(_ sender: Any?) {
        windowStateManager.toggleMainWindow()
    }
}
