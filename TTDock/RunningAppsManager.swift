//
//  RunningAppsManager.swift
//  TTDock
//
//  Created by TTDock on 2025/12/08.
//  阶段 1: 运行中应用管理器
//
//  功能: 获取和管理 Dock 上显示的运行中应用
//

import Cocoa

// MARK: - 协议定义

/// Workspace 提供者协议，用于依赖注入和测试
protocol WorkspaceProviding {
    var runningApplications: [NSRunningApplication] { get }
}

// MARK: - NSWorkspace 扩展

extension NSWorkspace: WorkspaceProviding {}

// MARK: - 运行应用管理器

/// 管理运行中应用的类
final class RunningAppsManager {
    
    // MARK: - 属性
    
    private let workspace: WorkspaceProviding
    
    // MARK: - 初始化
    
    /// 初始化管理器
    /// - Parameter workspaceProvider: 工作区提供者，默认为 NSWorkspace.shared
    init(workspaceProvider: WorkspaceProviding? = nil) {
        self.workspace = workspaceProvider ?? NSWorkspace.shared
    }
    
    // MARK: - 公共方法
    
    /// 获取 Dock 上显示的运行中应用
    ///
    /// 这会返回所有有 UI 的应用（排除后台进程和菜单栏应用）
    /// - Returns: 运行中的应用列表
    func getDockApps() -> [NSRunningApplication] {
        return workspace.runningApplications.filter { app in
            // 只返回有 Dock 图标的应用
            // activationPolicy:
            //   - .regular: 普通应用，有 Dock 图标
            //   - .accessory: 菜单栏应用，无 Dock 图标
            //   - .prohibited: 后台进程，无 UI
            return app.activationPolicy == .regular
        }
    }
    
    /// 获取所有运行中的应用（包括菜单栏应用）
    /// - Returns: 所有运行中的应用
    func getAllRunningApps() -> [NSRunningApplication] {
        return workspace.runningApplications.filter { app in
            return app.activationPolicy != .prohibited
        }
    }
    
    /// 通过 Bundle Identifier 查找应用
    /// - Parameter bundleIdentifier: 应用的 Bundle ID
    /// - Returns: 找到的应用，如果不存在返回 nil
    func findApp(bundleIdentifier: String) -> NSRunningApplication? {
        return workspace.runningApplications.first { app in
            return app.bundleIdentifier == bundleIdentifier
        }
    }
    
    /// 通过进程 ID 查找应用
    /// - Parameter pid: 进程 ID
    /// - Returns: 找到的应用，如果不存在返回 nil
    func findApp(pid: pid_t) -> NSRunningApplication? {
        return workspace.runningApplications.first { app in
            return app.processIdentifier == pid
        }
    }
    
    /// 通过应用名称查找应用（模糊匹配）
    /// - Parameter name: 应用名称
    /// - Returns: 找到的应用，如果不存在返回 nil
    func findApp(name: String) -> NSRunningApplication? {
        let lowercaseName = name.lowercased()
        return workspace.runningApplications.first { app in
            guard let appName = app.localizedName?.lowercased() else { return false }
            return appName.contains(lowercaseName)
        }
    }
    
    /// 检查应用是否在运行
    /// - Parameter bundleIdentifier: 应用的 Bundle ID
    /// - Returns: 是否在运行
    func isAppRunning(bundleIdentifier: String) -> Bool {
        return findApp(bundleIdentifier: bundleIdentifier) != nil
    }
    
    // MARK: - 调试方法
    
    /// 打印所有 Dock 应用
    func printDockApps() {
        let apps = getDockApps()
        print("📱 Dock 应用列表 (\(apps.count) 个):")
        for app in apps {
            let name = app.localizedName ?? "unknown"
            let bundleId = app.bundleIdentifier ?? "no-id"
            let isHidden = app.isHidden ? "🙈" : "👀"
            let isActive = app.isActive ? "✅" : "⬜"
            print("   \(isActive) \(isHidden) \(name) (\(bundleId))")
        }
    }
}




