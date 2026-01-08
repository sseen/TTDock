//
//  AppDelegate.swift
//  TTDock
//
//  Created by x0s1n on 2025/12/08.
//
//  功能: 为所有 Dock 应用提供 Windows 11 风格的点击切换功能
//

import Cocoa
import Sparkle

@main
class AppDelegate: NSObject, NSApplicationDelegate, SPUUpdaterDelegate {
    // MARK: - 属性

    private let dockService = TTDockService.shared
    private(set) lazy var windowStateManager = WindowStateManager()
    private var permissionsGuideWindowController: PermissionsGuideWindowController?

    /// 状态栏图标
    private var statusItem: NSStatusItem?

    /// Sparkle 自动更新控制器
    private lazy var updaterController: SPUStandardUpdaterController = .init(
        startingUpdater: true,
        updaterDelegate: self,
        userDriverDelegate: nil
    )

    // MARK: - SPUUpdaterDelegate

    func feedURLString(for _: SPUUpdater) -> String? {
        return "https://raw.githubusercontent.com/sseen/ohmydock/main/appcast.xml"
    }

    // MARK: - 应用生命周期

    func applicationDidFinishLaunching(_: Notification) {
        print("✅ TTDock 启动")

        // 设置状态栏图标
        setupStatusBar()

        // 启动服务
        dockService.start()
        dockService.printStatus()

        // A 方案：启动时缺权限弹一次引导 Sheet
        presentPermissionsGuideIfNeeded()
    }

    func applicationWillTerminate(_: Notification) {
        dockService.stop()
        print("👋 TTDock 已退出")
    }

    func applicationSupportsSecureRestorableState(_: NSApplication) -> Bool {
        return true
    }

    // MARK: - 状态栏

    private func setupStatusBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "dock.rectangle", accessibilityDescription: "TTDock")
        }

        let menu = NSMenu()

        // 动效设置
        let animationItem = NSMenuItem(title: "启用动效", action: #selector(toggleAnimation(_:)), keyEquivalent: "")
        animationItem.state = SettingsManager.shared.animationEnabled ? .on : .off
        menu.addItem(animationItem)

        menu.addItem(NSMenuItem.separator())

        // 设置
        menu.addItem(NSMenuItem(title: "设置...", action: #selector(openPreferences(_:)), keyEquivalent: ","))
        menu.addItem(NSMenuItem(title: "统计", action: #selector(openStatistics(_:)), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "权限设置...", action: #selector(openPermissionsGuide(_:)), keyEquivalent: ""))

        menu.addItem(NSMenuItem.separator())

        // 检查更新
        let checkUpdateItem = NSMenuItem(title: "检查更新...", action: #selector(SPUStandardUpdaterController.checkForUpdates(_:)), keyEquivalent: "")
        checkUpdateItem.target = updaterController
        menu.addItem(checkUpdateItem)

        // 调试
        menu.addItem(NSMenuItem(title: "打印状态", action: #selector(printServiceStatus(_:)), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "打印 Dock 应用", action: #selector(printDockApps(_:)), keyEquivalent: ""))

        menu.addItem(NSMenuItem.separator())

        // 退出
        menu.addItem(NSMenuItem(title: "退出 TTDock", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))

        statusItem?.menu = menu
    }

    // MARK: - Dock 点击处理

    func applicationShouldHandleReopen(_: NSApplication, hasVisibleWindows _: Bool) -> Bool {
        print("🔵 TTDock Dock 点击")
        windowStateManager.toggleMainWindow()
        return true
    }

    // MARK: - 菜单操作

    @objc private func toggleAnimation(_ sender: NSMenuItem) {
        let newValue = !SettingsManager.shared.animationEnabled
        SettingsManager.shared.animationEnabled = newValue
        sender.state = newValue ? .on : .off
    }

    @objc private func openPreferences(_: Any?) {
        PreferencesWindowController.showPreferences()
    }

    @objc private func openStatistics(_: Any?) {
        StatisticsWindowController.showStatistics()
    }

    @objc private func openPermissionsGuide(_: Any?) {
        presentPermissionsGuide(force: true)
    }

    @IBAction func toggleWindowVisibility(_: Any?) {
        windowStateManager.toggleMainWindow()
    }

    @objc private func printServiceStatus(_: Any?) {
        dockService.printStatus()
    }

    @objc private func printDockApps(_: Any?) {
        let apps = dockService.getDockApps()
        print("📱 Dock 应用列表 (\(apps.count) 个):")
        for app in apps {
            let name = app.localizedName ?? "unknown"
            let bundleId = app.bundleIdentifier ?? "no-id"
            let isHidden = app.isHidden ? "🙈" : "👀"
            let isActive = app.isActive ? "✅" : "⬜"
            print("   \(isActive) \(isHidden) \(name) (\(bundleId))")
        }
    }

    @IBAction func hideAllApps(_: Any?) {
        dockService.hideAllApps()
    }

    @IBAction func showAllApps(_: Any?) {
        dockService.showAllApps()
    }

    // MARK: - Permissions Guide

    private func presentPermissionsGuideIfNeeded() {
        let hasShown = UserDefaults.standard.bool(forKey: "TTDock.hasShownPermissionsGuide")
        guard !hasShown else { return }
        presentPermissionsGuide(force: false)
    }

    private func presentPermissionsGuide(force: Bool) {
        let monitor = dockService.dockMonitor
        guard force || !monitor.hasRequiredPermissions() else { return }

        // 确保主窗口可用（Sheet 需要 parent window）
        windowStateManager.showAllWindows()

        DispatchQueue.main.async { [weak self] in
            guard let self else { return }

            let parentWindow =
                NSApp.mainWindow ??
                NSApp.keyWindow ??
                NSApp.windows.first(where: { $0.isVisible && !($0 is NSPanel) }) ??
                NSApp.windows.first(where: { !($0 is NSPanel) })

            guard let parentWindow else { return }

            UserDefaults.standard.set(true, forKey: "TTDock.hasShownPermissionsGuide")

            let wc = PermissionsGuideWindowController(dockMonitor: monitor)
            self.permissionsGuideWindowController = wc
            wc.presentAsSheet(on: parentWindow)

            // 触发一次系统权限弹窗（如果尚未授权）
            monitor.requestRequiredPermissions()
        }
    }
}
