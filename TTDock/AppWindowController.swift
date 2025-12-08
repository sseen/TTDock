//
//  AppWindowController.swift
//  TTDock
//
//  Created by TTDock on 2025/12/08.
//  阶段 2: 应用窗口控制器
//
//  功能: 控制任意应用的隐藏/显示/激活，支持动效控制
//

import Cocoa

// MARK: - 应用窗口控制器

/// 控制应用窗口状态的类
final class AppWindowController {
    
    // MARK: - 属性
    
    /// 设置管理器
    private let settings: SettingsManager
    
    // MARK: - 初始化
    
    init(settings: SettingsManager = .shared) {
        self.settings = settings
    }
    
    // MARK: - 隐藏/显示控制
    
    /// 隐藏应用
    /// - Parameter app: 要隐藏的应用
    /// - Returns: 操作是否成功
    @discardableResult
    func hideApp(_ app: NSRunningApplication?) -> Bool {
        guard let app = app else {
            print("⚠️ hideApp: app is nil")
            return false
        }
        
        if settings.animationEnabled {
            return hideAppWithAnimation(app)
        } else {
            return hideAppWithoutAnimation(app)
        }
    }
    
    /// 无动效隐藏
    private func hideAppWithoutAnimation(_ app: NSRunningApplication) -> Bool {
        let result = app.hide()
        print("📍 hideApp (无动效): \(app.localizedName ?? "unknown") → \(result ? "成功" : "失败")")
        return result
    }
    
    /// 有动效隐藏（使用系统默认动效）
    private func hideAppWithAnimation(_ app: NSRunningApplication) -> Bool {
        // NSRunningApplication.hide() 使用系统默认动效
        // 可以通过 AppleScript 或 Accessibility API 实现自定义动效
        let result = app.hide()
        print("📍 hideApp (有动效): \(app.localizedName ?? "unknown") → \(result ? "成功" : "失败")")
        return result
    }
    
    /// 取消隐藏应用
    /// - Parameter app: 要显示的应用
    /// - Returns: 操作是否成功
    @discardableResult
    func unhideApp(_ app: NSRunningApplication?) -> Bool {
        guard let app = app else {
            print("⚠️ unhideApp: app is nil")
            return false
        }
        
        if settings.animationEnabled {
            return unhideAppWithAnimation(app)
        } else {
            return unhideAppWithoutAnimation(app)
        }
    }
    
    /// 无动效显示
    private func unhideAppWithoutAnimation(_ app: NSRunningApplication) -> Bool {
        let result = app.unhide()
        print("📍 unhideApp (无动效): \(app.localizedName ?? "unknown") → \(result ? "成功" : "失败")")
        return result
    }
    
    /// 有动效显示
    private func unhideAppWithAnimation(_ app: NSRunningApplication) -> Bool {
        let result = app.unhide()
        print("📍 unhideApp (有动效): \(app.localizedName ?? "unknown") → \(result ? "成功" : "失败")")
        return result
    }
    
    /// 激活应用（带到前台）
    /// - Parameter app: 要激活的应用
    /// - Returns: 操作是否成功
    @discardableResult
    func activateApp(_ app: NSRunningApplication?) -> Bool {
        guard let app = app else {
            print("⚠️ activateApp: app is nil")
            return false
        }
        
        // 先取消隐藏
        _ = app.unhide()
        
        // 然后激活
        let result = app.activate(options: [.activateIgnoringOtherApps])
        print("📍 activateApp: \(app.localizedName ?? "unknown") → \(result ? "成功" : "失败")")
        return result
    }
    
    // MARK: - 状态查询
    
    /// 检查应用是否隐藏
    func isAppHidden(_ app: NSRunningApplication?) -> Bool {
        return app?.isHidden ?? false
    }
    
    /// 检查应用是否活跃
    func isAppActive(_ app: NSRunningApplication?) -> Bool {
        return app?.isActive ?? false
    }
    
    /// 检查应用是否有可见窗口
    func hasVisibleWindows(_ app: NSRunningApplication?) -> Bool {
        guard let app = app else { return false }
        return !app.isHidden
    }
    
    // MARK: - 组合操作
    
    /// 显示并激活应用
    /// - Parameter app: 要显示的应用
    /// - Returns: 操作是否成功
    @discardableResult
    func showAndActivateApp(_ app: NSRunningApplication?) -> Bool {
        guard let app = app else { return false }
        
        let unhideResult = unhideApp(app)
        let activateResult = app.activate(options: [.activateIgnoringOtherApps])
        
        print("📍 showAndActivateApp: \(app.localizedName ?? "unknown") → unhide=\(unhideResult), activate=\(activateResult)")
        return unhideResult || activateResult
    }
    
    // MARK: - 批量操作
    
    /// 隐藏所有应用（除了 Finder）
    @discardableResult
    func hideAllApps() -> Int {
        let apps = NSWorkspace.shared.runningApplications.filter { app in
            app.activationPolicy == .regular && 
            app.bundleIdentifier != "com.apple.finder"
        }
        
        var hiddenCount = 0
        for app in apps {
            if hideApp(app) {
                hiddenCount += 1
            }
        }
        
        return hiddenCount
    }
    
    /// 显示所有隐藏的应用
    @discardableResult
    func unhideAllApps() -> Int {
        let apps = NSWorkspace.shared.runningApplications.filter { app in
            app.activationPolicy == .regular && app.isHidden
        }
        
        var unhiddenCount = 0
        for app in apps {
            if unhideApp(app) {
                unhiddenCount += 1
            }
        }
        
        return unhiddenCount
    }
}
