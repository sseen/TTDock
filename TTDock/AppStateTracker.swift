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
    
    // MARK: - 初始化
    
    init(windowController: AppWindowController = AppWindowController()) {
        self.windowController = windowController
    }
    
    // MARK: - 状态追踪
    
    /// 检查应用是否被用户隐藏
    /// - Parameter bundleId: 应用的 bundle identifier
    /// - Returns: 是否被用户隐藏
    func wasHiddenByUser(bundleId: String) -> Bool {
        return hiddenByUserStates[bundleId] ?? false
    }
    
    /// 标记应用为用户隐藏
    /// - Parameter bundleId: 应用的 bundle identifier
    func markAsHiddenByUser(bundleId: String) {
        hiddenByUserStates[bundleId] = true
        print("📍 标记为已隐藏: \(bundleId)")
    }
    
    /// 清除应用的隐藏标记
    /// - Parameter bundleId: 应用的 bundle identifier
    func clearHiddenState(bundleId: String) {
        hiddenByUserStates[bundleId] = false
        print("📍 清除隐藏标记: \(bundleId)")
    }
    
    // MARK: - 切换逻辑
    
    /// 确定应该对应用执行什么操作
    /// - Parameter app: 目标应用
    /// - Returns: 应执行的操作
    func determineAction(for app: NSRunningApplication) -> AppToggleAction {
        guard let bundleId = app.bundleIdentifier else {
            return .none
        }
        
        return determineAction(
            bundleId: bundleId,
            isHidden: app.isHidden,
            isActive: app.isActive,
            wasHiddenByUser: wasHiddenByUser(bundleId: bundleId)
        )
    }
    
    /// 确定应该对应用执行什么操作（纯逻辑版本，便于测试）
    /// - Parameters:
    ///   - bundleId: 应用的 bundle identifier
    ///   - isHidden: 应用是否隐藏
    ///   - isActive: 应用是否活跃
    ///   - wasHiddenByUser: 是否被用户隐藏
    /// - Returns: 应执行的操作
    func determineAction(
        bundleId: String,
        isHidden: Bool,
        isActive: Bool,
        wasHiddenByUser: Bool
    ) -> AppToggleAction {
        
        print("📍 determineAction: bundleId=\(bundleId)")
        print("   isHidden=\(isHidden), isActive=\(isActive), wasHiddenByUser=\(wasHiddenByUser)")
        
        // 情况 1: 之前被用户隐藏 → 显示
        if wasHiddenByUser {
            print("   → 操作: show (因为 wasHiddenByUser)")
            return .show
        }
        
        // 情况 2: 当前被隐藏 → 显示
        if isHidden {
            print("   → 操作: show (因为 isHidden)")
            return .show
        }
        
        // 情况 3: 可见且活跃 → 隐藏
        if isActive {
            print("   → 操作: hide (因为 isActive)")
            return .hide
        }
        
        // 情况 4: 可见但不活跃 → 激活
        print("   → 操作: activate (默认)")
        return .activate
    }
    
    // MARK: - 执行操作
    
    /// 执行应用切换
    /// - Parameter app: 目标应用
    func performToggle(for app: NSRunningApplication) {
        guard let bundleId = app.bundleIdentifier else {
            print("⚠️ 应用没有 bundle identifier")
            return
        }
        
        let action = determineAction(for: app)
        
        switch action {
        case .show:
            // 显示应用
            clearHiddenState(bundleId: bundleId)
            windowController.showAndActivateApp(app)
            
        case .hide:
            // 隐藏应用
            markAsHiddenByUser(bundleId: bundleId)
            windowController.hideApp(app)
            
        case .activate:
            // 激活应用
            windowController.activateApp(app)
            
        case .none:
            print("📍 无操作")
        }
    }
    
    /// 通过 bundle ID 执行应用切换
    /// - Parameter bundleId: 应用的 bundle identifier
    func performToggle(bundleId: String) {
        guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundleId).first else {
            print("⚠️ 找不到应用: \(bundleId)")
            return
        }
        
        performToggle(for: app)
    }
    
    // MARK: - 状态查询
    
    /// 获取所有被用户隐藏的应用
    /// - Returns: bundle identifier 列表
    func getAllHiddenByUser() -> [String] {
        return hiddenByUserStates.filter { $0.value }.map { $0.key }
    }
    
    /// 清除所有状态
    func clearAllStates() {
        hiddenByUserStates.removeAll()
        print("📍 已清除所有状态")
    }
    
    // MARK: - 调试
    
    /// 打印当前状态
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

