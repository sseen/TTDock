//
//  AppStateTracker.swift
//  TTDock
//
//  Created by TTDock on 2025/12/08.
//  阶段 4: 应用状态追踪器
//
//  功能: 为每个应用追踪状态，实现 Windows 11 风格的切换逻辑
//

import Cocoa

// MARK: - 切换操作类型

/// 应用切换时应执行的操作
enum AppToggleAction: Equatable {
    case show       // 显示应用
    case hide       // 隐藏应用
    case activate   // 激活应用（带到前台）
    case none       // 无操作
}

// MARK: - 应用状态追踪器

/// 追踪每个应用的状态，实现智能切换逻辑
final class AppStateTracker {
    
    // MARK: - 属性
    
    /// 存储每个应用是否被用户隐藏的状态
    /// Key: bundle identifier, Value: 是否被用户隐藏
    private var hiddenByUserStates: [String: Bool] = [:]
    
    /// 应用窗口控制器
    private let windowController: AppWindowController
    
    /// 上次点击时间（用于防抖）
    private var lastClickTime: [String: Date] = [:]
    
    /// 防抖间隔（秒）
    private let debounceInterval: TimeInterval = 0.3
    
    // MARK: - 初始化
    
    init(windowController: AppWindowController = AppWindowController()) {
        self.windowController = windowController
    }
    
    // MARK: - 状态追踪
    
    /// 检查应用是否被用户隐藏
    func wasHiddenByUser(bundleId: String) -> Bool {
        return hiddenByUserStates[bundleId] ?? false
    }
    
    /// 标记应用为用户隐藏
    func markAsHiddenByUser(bundleId: String) {
        hiddenByUserStates[bundleId] = true
        print("📍 标记为已隐藏: \(bundleId)")
    }
    
    /// 清除应用的隐藏标记
    func clearHiddenState(bundleId: String) {
        hiddenByUserStates[bundleId] = false
        print("📍 清除隐藏标记: \(bundleId)")
    }
    
    // MARK: - 防抖检查
    
    /// 检查是否应该处理这次点击（防抖）
    private func shouldProcessClick(bundleId: String) -> Bool {
        let now = Date()
        if let lastClick = lastClickTime[bundleId] {
            if now.timeIntervalSince(lastClick) < debounceInterval {
                print("⚠️ 防抖: 忽略过快的点击 \(bundleId)")
                return false
            }
        }
        lastClickTime[bundleId] = now
        return true
    }
    
    // MARK: - 切换逻辑
    
    /// 确定应该对应用执行什么操作
    func determineAction(for app: NSRunningApplication) -> AppToggleAction {
        guard let bundleId = app.bundleIdentifier else {
            return .none
        }
        
        let isHidden = app.isHidden
        let isActive = app.isActive
        let wasHidden = wasHiddenByUser(bundleId: bundleId)
        
        print("📍 determineAction: \(app.localizedName ?? bundleId)")
        print("   isHidden=\(isHidden), isActive=\(isActive), wasHiddenByUser=\(wasHidden)")
        
        // 情况 1: 我们之前隐藏了这个应用 → 显示
        if wasHidden {
            print("   → 操作: show (wasHiddenByUser=true)")
            return .show
        }
        
        // 情况 2: 应用当前是隐藏状态 → 显示
        if isHidden {
            print("   → 操作: show (isHidden=true)")
            return .show
        }
        
        // 情况 3: 应用可见
        // 关键改进：检查应用是否是当前最前端的应用
        if let frontApp = NSWorkspace.shared.frontmostApplication,
           frontApp.bundleIdentifier == bundleId {
            // 应用是最前端的 → 隐藏
            print("   → 操作: hide (是最前端应用)")
            return .hide
        }
        
        // 情况 4: 应用可见但不是最前端 → 激活
        print("   → 操作: activate (不是最前端)")
        return .activate
    }
    
    // MARK: - 执行操作
    
    /// 执行应用切换
    func performToggle(for app: NSRunningApplication) {
        guard let bundleId = app.bundleIdentifier else {
            print("⚠️ 应用没有 bundle identifier")
            return
        }
        
        // 防抖检查
        guard shouldProcessClick(bundleId: bundleId) else {
            return
        }
        
        print("\n🔄 执行切换: \(app.localizedName ?? bundleId)")
        
        let action = determineAction(for: app)
        
        switch action {
        case .show:
            print("   ▶️ 执行: 显示应用")
            clearHiddenState(bundleId: bundleId)
            windowController.showAndActivateApp(app)
            
        case .hide:
            print("   ▶️ 执行: 隐藏应用")
            markAsHiddenByUser(bundleId: bundleId)
            windowController.hideApp(app)
            
        case .activate:
            print("   ▶️ 执行: 激活应用")
            windowController.activateApp(app)
            
        case .none:
            print("   ▶️ 无操作")
        }
        
        print("")
    }
    
    /// 通过 bundle ID 执行应用切换
    func performToggle(bundleId: String) {
        guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundleId).first else {
            print("⚠️ 找不到应用: \(bundleId)")
            return
        }
        
        performToggle(for: app)
    }
    
    // MARK: - 状态查询
    
    func getAllHiddenByUser() -> [String] {
        return hiddenByUserStates.filter { $0.value }.map { $0.key }
    }
    
    func clearAllStates() {
        hiddenByUserStates.removeAll()
        lastClickTime.removeAll()
        print("📍 已清除所有状态")
    }
    
    // MARK: - 调试
    
    func printCurrentStates() {
        print("📊 应用状态追踪:")
        if hiddenByUserStates.isEmpty {
            print("   (无追踪状态)")
        } else {
            for (bundleId, isHidden) in hiddenByUserStates {
                let status = isHidden ? "🙈 已隐藏" : "👀 可见"
                print("   \(status) \(bundleId)")
            }
        }
    }
}
