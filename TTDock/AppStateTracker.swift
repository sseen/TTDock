//
//  AppStateTracker.swift
//  TTDock
//
//  Created by TTDock on 2025/12/08.
//  阶段 4: 应用状态追踪器
//

import Cocoa

// MARK: - 切换操作类型

enum AppToggleAction: Equatable {
    case show
    case hide
    case activate
    case none
}

// MARK: - 应用状态追踪器

final class AppStateTracker {
    // MARK: - 属性

    private var hiddenByUserStates: [String: Bool] = [:]
    private let windowController: AppWindowController
    private var lastClickTime: [String: Date] = [:]
    private let debounceInterval: TimeInterval = 0.3

    // MARK: - 初始化

    init(windowController: AppWindowController = AppWindowController()) {
        self.windowController = windowController
    }

    // MARK: - 状态追踪

    func wasHiddenByUser(bundleId: String) -> Bool {
        return hiddenByUserStates[bundleId] ?? false
    }

    func markAsHiddenByUser(bundleId: String) {
        hiddenByUserStates[bundleId] = true
        print("📍 标记为已隐藏: \(bundleId)")
    }

    func clearHiddenState(bundleId: String) {
        hiddenByUserStates[bundleId] = false
        print("📍 清除隐藏标记: \(bundleId)")
    }

    // MARK: - 防抖检查

    private func shouldProcessClick(bundleId: String) -> Bool {
        let now = Date()
        if let lastClick = lastClickTime[bundleId] {
            if now.timeIntervalSince(lastClick) < debounceInterval {
                print("⚠️ 防抖: 忽略过快的点击")
                return false
            }
        }
        lastClickTime[bundleId] = now
        return true
    }

    // MARK: - 切换逻辑

    /// 确定应该执行什么操作
    /// - Parameters:
    ///   - app: 目标应用
    ///   - wasAlreadyFrontmost: 点击前应用是否已经在最前端（关键参数！）
    func determineAction(for app: NSRunningApplication, wasAlreadyFrontmost: Bool) -> AppToggleAction {
        guard let bundleId = app.bundleIdentifier else {
            return .none
        }

        let isHidden = app.isHidden
        let wasHidden = wasHiddenByUser(bundleId: bundleId)

        print("📍 determineAction: \(app.localizedName ?? bundleId)")
        print("   isHidden=\(isHidden), wasHiddenByUser=\(wasHidden), wasAlreadyFrontmost=\(wasAlreadyFrontmost)")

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

        // 🔑 关键逻辑：只有当点击前应用就已经在最前端时，才隐藏
        // 如果点击前不在最前端，说明用户是想激活它，macOS 已经处理了
        if wasAlreadyFrontmost {
            print("   → 操作: hide (点击前就在前台)")
            return .hide
        }

        // 情况 4: 点击前不在最前端 → macOS 已经激活了，我们不需要做任何事
        print("   → 操作: none (点击前不在前台，macOS 已处理)")
        return .none
    }

    // MARK: - 执行操作

    /// 执行应用切换
    /// - Parameters:
    ///   - app: 目标应用
    ///   - wasAlreadyFrontmost: 点击前应用是否已经在最前端
    func performToggle(for app: NSRunningApplication, wasAlreadyFrontmost: Bool) {
        guard let bundleId = app.bundleIdentifier else {
            print("⚠️ 应用没有 bundle identifier")
            return
        }

        guard shouldProcessClick(bundleId: bundleId) else {
            return
        }

        print("\n🔄 执行切换: \(app.localizedName ?? bundleId)")

        let action = determineAction(for: app, wasAlreadyFrontmost: wasAlreadyFrontmost)

        switch action {
        case .show:
            print("   ▶️ 执行: 显示应用")
            clearHiddenState(bundleId: bundleId)
            windowController.showAndActivateApp(app)

        case .hide:
            print("   ▶️ 执行: 隐藏应用")
            markAsHiddenByUser(bundleId: bundleId)
            HideStatisticsManager.shared.recordHide(bundleId: bundleId, appName: app.localizedName ?? bundleId)

            // 延迟隐藏：等待 macOS 完成 Dock 点击的激活处理
            // 否则 hide() 会失败，因为系统正在激活该应用
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
                self?.hideAndVerify(app, attemptsLeft: 3)
            }

        case .activate:
            print("   ▶️ 执行: 激活应用")
            windowController.activateApp(app)

        case .none:
            print("   ▶️ 无操作 (macOS 已处理)")
        }

        print("")
    }

    /// 隐藏应用并以 isHidden 实际状态校验，未生效则重试
    /// macOS 27 起 NSRunningApplication.hide() 无论成功与否都返回 false，不能依赖返回值
    private func hideAndVerify(_ app: NSRunningApplication, attemptsLeft: Int) {
        windowController.hideApp(app)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
            if app.isHidden || app.isTerminated {
                return
            }
            guard attemptsLeft > 1 else {
                print("   ⚠️ 隐藏失败: \(app.localizedName ?? "unknown")")
                return
            }
            print("   ⚠️ 隐藏未生效，重试...")
            self?.hideAndVerify(app, attemptsLeft: attemptsLeft - 1)
        }
    }

    /// 通过 bundle ID 执行应用切换
    func performToggle(bundleId: String, wasAlreadyFrontmost: Bool) {
        guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundleId).first else {
            print("⚠️ 找不到应用: \(bundleId)")
            return
        }

        performToggle(for: app, wasAlreadyFrontmost: wasAlreadyFrontmost)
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
