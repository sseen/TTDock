//
//  AnimationController.swift
//  TTDock
//
//  Created by TTDock on 2025/12/08.
//  动效控制器 - 实现各种窗口动画效果
//

import Cocoa

// MARK: - 动效控制器

/// 控制窗口动画效果的类
final class AnimationController {
    
    // MARK: - 单例
    
    static let shared = AnimationController()
    
    // MARK: - 属性
    
    private let settings = SettingsManager.shared
    
    // MARK: - 公共方法
    
    /// 执行隐藏动画
    /// - Parameters:
    ///   - app: 要隐藏的应用
    ///   - completion: 完成回调
    func performHideAnimation(for app: NSRunningApplication, completion: (() -> Void)? = nil) {
        guard settings.animationEnabled else {
            // 无动效，直接隐藏
            app.hide()
            completion?()
            return
        }
        
        let animationType = settings.animationType
        let duration = settings.animationDuration
        
        print("🎬 执行隐藏动画: \(animationType.name), 时长: \(duration)s")
        
        switch animationType {
        case .none:
            app.hide()
            completion?()
            
        case .fade:
            // 淡出效果 - 使用系统默认
            app.hide()
            completion?()
            
        case .scale:
            // 缩放效果 - 使用 AppleScript 最小化
            minimizeAppWithScale(app, completion: completion)
            
        case .genie:
            // 魔术效果 - 使用最小化到 Dock
            minimizeAppWithGenie(app, completion: completion)
            
        case .slideDown:
            // 向下滑动 - 使用自定义动画
            slideDownApp(app, completion: completion)
            
        case .slideUp:
            // 向上滑动 - 使用自定义动画
            slideUpApp(app, completion: completion)
        }
    }
    
    /// 执行显示动画
    /// - Parameters:
    ///   - app: 要显示的应用
    ///   - completion: 完成回调
    func performShowAnimation(for app: NSRunningApplication, completion: (() -> Void)? = nil) {
        guard settings.animationEnabled else {
            app.unhide()
            app.activate(options: [.activateIgnoringOtherApps])
            completion?()
            return
        }
        
        let animationType = settings.animationType
        
        print("🎬 执行显示动画: \(animationType.name)")
        
        switch animationType {
        case .none:
            app.unhide()
            app.activate(options: [.activateIgnoringOtherApps])
            completion?()
            
        case .fade:
            app.unhide()
            app.activate(options: [.activateIgnoringOtherApps])
            completion?()
            
        case .scale, .genie:
            // 从最小化恢复
            unminimizeApp(app, completion: completion)
            
        case .slideDown, .slideUp:
            app.unhide()
            app.activate(options: [.activateIgnoringOtherApps])
            completion?()
        }
    }
    
    // MARK: - 私有方法 - 动画实现
    
    /// 使用缩放效果最小化
    private func minimizeAppWithScale(_ app: NSRunningApplication, completion: (() -> Void)?) {
        // 先设置 Dock 的最小化效果为缩放
        setDockMinimizeEffect(genie: false)
        
        // 最小化所有窗口
        minimizeAllWindows(of: app)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            completion?()
        }
    }
    
    /// 使用魔术效果最小化
    private func minimizeAppWithGenie(_ app: NSRunningApplication, completion: (() -> Void)?) {
        // 设置 Dock 的最小化效果为魔术效果
        setDockMinimizeEffect(genie: true)
        
        // 最小化所有窗口
        minimizeAllWindows(of: app)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            completion?()
        }
    }
    
    /// 向下滑动隐藏
    private func slideDownApp(_ app: NSRunningApplication, completion: (() -> Void)?) {
        // 使用 AppleScript 实现滑动效果
        // 由于系统限制，这里使用最小化作为替代
        minimizeAllWindows(of: app)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            completion?()
        }
    }
    
    /// 向上滑动隐藏
    private func slideUpApp(_ app: NSRunningApplication, completion: (() -> Void)?) {
        // 由于系统限制，这里使用隐藏作为替代
        app.hide()
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            completion?()
        }
    }
    
    /// 从最小化恢复
    private func unminimizeApp(_ app: NSRunningApplication, completion: (() -> Void)?) {
        app.unhide()
        app.activate(options: [.activateIgnoringOtherApps])
        
        // 使用 AppleScript 恢复所有窗口
        let script = """
        tell application "\(app.localizedName ?? "")"
            activate
            try
                set miniaturized of every window to false
            end try
        end tell
        """
        
        runAppleScript(script)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            completion?()
        }
    }
    
    /// 最小化应用的所有窗口
    private func minimizeAllWindows(of app: NSRunningApplication) {
        guard let appName = app.localizedName else {
            app.hide()
            return
        }
        
        let script = """
        tell application "\(appName)"
            try
                set miniaturized of every window to true
            end try
        end tell
        """
        
        runAppleScript(script)
    }
    
    /// 设置 Dock 最小化效果
    /// - Parameter genie: true 为魔术效果，false 为缩放效果
    private func setDockMinimizeEffect(genie: Bool) {
        let effect = genie ? "genie" : "scale"
        let script = """
        do shell script "defaults write com.apple.dock mineffect -string \(effect)"
        """
        runAppleScript(script)
        
        // 注意：需要重启 Dock 才能生效，但这会影响用户体验
        // 所以我们不重启 Dock，效果可能不会立即改变
    }
    
    /// 运行 AppleScript
    @discardableResult
    private func runAppleScript(_ script: String) -> Bool {
        var error: NSDictionary?
        if let scriptObject = NSAppleScript(source: script) {
            scriptObject.executeAndReturnError(&error)
            if let error = error {
                print("⚠️ AppleScript 错误: \(error)")
                return false
            }
            return true
        }
        return false
    }
}
