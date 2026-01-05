//
//  TTDockService.swift
//  TTDock
//
//  Created by TTDock on 2025/12/08.
//  阶段 5: 主服务 - 整合所有组件
//

import Cocoa

// MARK: - TTDock 服务

final class TTDockService {
    
    // MARK: - 单例
    
    static let shared = TTDockService()
    
    // MARK: - 组件
    
    let appsManager: RunningAppsManager
    let windowController: AppWindowController
    let dockMonitor: DockClickMonitor
    let stateTracker: AppStateTracker
    
    // MARK: - 状态
    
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
    
    func start() {
        guard !isRunning else {
            print("⚠️ 服务已在运行")
            return
        }

        // 启动 Dock 点击监听，使用新的回调签名
        dockMonitor.startMonitoring { [weak self] bundleId, wasAlreadyFrontmost in
            self?.handleDockClick(bundleId: bundleId, wasAlreadyFrontmost: wasAlreadyFrontmost)
        }
        
        isRunning = true
        if dockMonitor.isMonitoring {
            print("🚀 TTDockService 已启动")
        } else {
            print("⏳ TTDockService 启动中：等待权限授权后自动启用监听")
        }
        appsManager.printDockApps()
    }
    
    func stop() {
        dockMonitor.stopMonitoring()
        stateTracker.clearAllStates()
        isRunning = false
        print("🛑 TTDockService 已停止")
    }
    
    // MARK: - Dock 点击处理
    
    private func handleDockClick(bundleId: String, wasAlreadyFrontmost: Bool) {
        print("🖱️ Dock 点击: \(bundleId), 点击前在前台: \(wasAlreadyFrontmost)")
        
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
        
        // 执行切换，传递 wasAlreadyFrontmost 参数
        stateTracker.performToggle(for: app, wasAlreadyFrontmost: wasAlreadyFrontmost)
    }
    
    // MARK: - 公共 API
    
    func toggleApp(bundleId: String) {
        // 对于手动调用，假设应用在前台
        stateTracker.performToggle(bundleId: bundleId, wasAlreadyFrontmost: true)
    }
    
    func toggleApp(_ app: NSRunningApplication) {
        stateTracker.performToggle(for: app, wasAlreadyFrontmost: true)
    }
    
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
    
    func showAllApps() {
        let hiddenApps = stateTracker.getAllHiddenByUser()
        for bundleId in hiddenApps {
            if let app = appsManager.findApp(bundleIdentifier: bundleId) {
                stateTracker.clearHiddenState(bundleId: bundleId)
                windowController.showAndActivateApp(app)
            }
        }
    }
    
    func getDockApps() -> [NSRunningApplication] {
        return appsManager.getDockApps()
    }
    
    // MARK: - 权限
    
    func hasAccessibilityPermission() -> Bool {
        return dockMonitor.hasAccessibilityPermission()
    }
    
    func requestAccessibilityPermission() {
        dockMonitor.requestAccessibilityPermission()
    }
    
    // MARK: - 调试
    
    func printStatus() {
        print("📊 TTDockService 状态:")
        print("   运行中: \(isRunning)")
        print("   辅助功能权限: \(hasAccessibilityPermission())")
        print("   Dock 点击监听: \(dockMonitor.isMonitoring)")
        print("   Dock 应用数量: \(getDockApps().count)")
        stateTracker.printCurrentStates()
    }
}
