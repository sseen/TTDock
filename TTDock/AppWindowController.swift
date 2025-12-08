//
//  AppWindowController.swift
//  TTDock
//
//  Created by TTDock on 2025/12/08.
//  阶段 2: 应用窗口控制器
//
//  功能: 控制任意应用的隐藏/显示/激活
//

import Cocoa

// MARK: - 应用窗口控制器

/// 控制应用窗口状态的类
final class AppWindowController {
    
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
        
        let result = app.hide()
        print("📍 hideApp: \(app.localizedName ?? "unknown") → \(result ? "成功" : "失败")")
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
        
        let result = app.unhide()
        print("📍 unhideApp: \(app.localizedName ?? "unknown") → \(result ? "成功" : "失败")")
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
    /// - Parameter app: 要检查的应用
    /// - Returns: 是否隐藏
    func isAppHidden(_ app: NSRunningApplication?) -> Bool {
        return app?.isHidden ?? false
    }
    
    /// 检查应用是否活跃（在前台）
    /// - Parameter app: 要检查的应用
    /// - Returns: 是否活跃
    func isAppActive(_ app: NSRunningApplication?) -> Bool {
        return app?.isActive ?? false
    }
    
    /// 检查应用是否有可见窗口
    /// - Parameter app: 要检查的应用
    /// - Returns: 是否有可见窗口
    func hasVisibleWindows(_ app: NSRunningApplication?) -> Bool {
        guard let app = app else { return false }
        // 如果应用没被隐藏，我们认为它有可见窗口
        // 更精确的检测需要使用 Accessibility API
        return !app.isHidden
    }
    
    // MARK: - 组合操作
    
    /// 显示并激活应用
    /// - Parameter app: 要显示的应用
    /// - Returns: 操作是否成功
    @discardableResult
    func showAndActivateApp(_ app: NSRunningApplication?) -> Bool {
        guard let app = app else { return false }
        
        // 取消隐藏
        let unhideResult = app.unhide()
        
        // 激活
        let activateResult = app.activate(options: [.activateIgnoringOtherApps])
        
        print("📍 showAndActivateApp: \(app.localizedName ?? "unknown") → unhide=\(unhideResult), activate=\(activateResult)")
        return unhideResult || activateResult
    }
    
    // MARK: - 批量操作
    
    /// 隐藏所有应用（除了 Finder）
    /// - Returns: 隐藏的应用数量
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
    /// - Returns: 显示的应用数量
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

