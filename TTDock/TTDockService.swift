//
//  TTDockService.swift
//  TTDock
//
//  Created by TTDock on 2025/12/08.
//  阶段 5: 主服务 - 整合所有组件
//
//  功能: 为所有 Dock 应用提供 Windows 11 风格的点击切换功能
//

import Cocoa

// MARK: - TTDock 服务

/// TTDock 主服务类，整合所有组件
final class TTDockService {
    
    // MARK: - 单例
    
    static let shared = TTDockService()
    
    // MARK: - 组件
    
    /// 运行应用管理器
    let appsManager: RunningAppsManager
    
    /// 应用窗口控制器
    let windowController: AppWindowController
    
    /// Dock 点击监听器
    let dockMonitor: DockClickMonitor
    
    /// 应用状态追踪器
    let stateTracker: AppStateTracker
    
    // MARK: - 状态
    
    /// 服务是否正在运行
    private(set) var isRunning: Bool = false
    
    // MARK: - 初始化
    
    private init() {
        self.appsManager = RunningAppsManager()
        self.windowController = AppWindowController()
        self.dockMonitor = DockClickMonitor()
        self.stateTracker = AppStateTracker(windowController: windowController)
        
        print("✅ TTDockService 初始化完成")
    }
    
    // MARK: - 服务控制
    
    /// 启动服务
    func start() {
        guard !isRunning else {
            print("⚠️ 服务已在运行")
            return
        }
        
        // 检查权限
        if !dockMonitor.hasAccessibilityPermission() {
            print("⚠️ 需要辅助功能权限")
            dockMonitor.requestAccessibilityPermission()
            // 继续运行，但监听可能无法工作
        }
        
        // 启动 Dock 点击监听
        dockMonitor.startMonitoring { [weak self] bundleId in
            self?.handleDockClick(bundleId: bundleId)
        }
        
        isRunning = true
        print("🚀 TTDockService 已启动")
        
        // 打印当前 Dock 应用
        appsManager.printDockApps()
    }
    
    /// 停止服务
    func stop() {
        dockMonitor.stopMonitoring()
        stateTracker.clearAllStates()
        isRunning = false
        print("🛑 TTDockService 已停止")
    }
    
    // MARK: - Dock 点击处理
    
    /// 处理 Dock 点击事件
    /// - Parameter bundleId: 被点击应用的 bundle identifier
    private func handleDockClick(bundleId: String) {
        print("🖱️ Dock 点击: \(bundleId)")
        
        // 排除 TTDock 自己
        if bundleId == Bundle.main.bundleIdentifier {
            print("   跳过: TTDock 自己")
            return
        }
        
        // 查找应用
        guard let app = appsManager.findApp(bundleIdentifier: bundleId) else {
            print("   ⚠️ 找不到应用: \(bundleId)")
            return
        }
        
        // 执行切换
        stateTracker.performToggle(for: app)
    }
    
    // MARK: - 公共 API
    
    /// 切换指定应用的显示状态
    /// - Parameter bundleId: 应用的 bundle identifier
    func toggleApp(bundleId: String) {
        stateTracker.performToggle(bundleId: bundleId)
    }
    
    /// 切换指定应用的显示状态
    /// - Parameter app: 应用
    func toggleApp(_ app: NSRunningApplication) {
        stateTracker.performToggle(for: app)
    }
    
    /// 隐藏所有应用
    func hideAllApps() {
        let apps = appsManager.getDockApps()
        for app in apps {
            if let bundleId = app.bundleIdentifier,
               bundleId != "com.apple.finder",
               bundleId != Bundle.main.bundleIdentifier {
                stateTracker.markAsHiddenByUser(bundleId: bundleId)
                windowController.hideApp(app)
            }
        }
    }
    
    /// 显示所有隐藏的应用
    func showAllApps() {
        let hiddenApps = stateTracker.getAllHiddenByUser()
        for bundleId in hiddenApps {
            if let app = appsManager.findApp(bundleIdentifier: bundleId) {
                stateTracker.clearHiddenState(bundleId: bundleId)
                windowController.showAndActivateApp(app)
            }
        }
    }
    
    /// 获取 Dock 上的应用列表
    func getDockApps() -> [NSRunningApplication] {
        return appsManager.getDockApps()
    }
    
    // MARK: - 权限
    
    /// 检查是否有辅助功能权限
    func hasAccessibilityPermission() -> Bool {
        return dockMonitor.hasAccessibilityPermission()
    }
    
    /// 请求辅助功能权限
    func requestAccessibilityPermission() {
        dockMonitor.requestAccessibilityPermission()
    }
    
    // MARK: - 调试
    
    /// 打印服务状态
    func printStatus() {
        print("📊 TTDockService 状态:")
        print("   运行中: \(isRunning)")
        print("   辅助功能权限: \(hasAccessibilityPermission())")
        print("   Dock 应用数量: \(getDockApps().count)")
        stateTracker.printCurrentStates()
    }
}

