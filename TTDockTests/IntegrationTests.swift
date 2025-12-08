//
//  IntegrationTests.swift
//  TTDockTests
//
//  Created by TTDock on 2025/12/08.
//  阶段 5: 集成测试
//

import XCTest
@testable import TTDock

// MARK: - 集成测试

final class IntegrationTests: XCTestCase {
    
    var service: TTDockService!
    
    override func setUp() {
        super.setUp()
        service = TTDockService.shared
    }
    
    override func tearDown() {
        service.stop()
        super.tearDown()
    }
    
    // MARK: - 测试: 服务生命周期
    
    /// 测试: 服务启动和停止
    func test_serviceLifecycle() {
        // Given
        XCTAssertFalse(service.isRunning, "初始状态应为未运行")
        
        // When: 启动
        service.start()
        
        // Then
        XCTAssertTrue(service.isRunning, "启动后应为运行状态")
        
        // When: 停止
        service.stop()
        
        // Then
        XCTAssertFalse(service.isRunning, "停止后应为未运行状态")
    }
    
    /// 测试: 重复启动不应崩溃
    func test_startTwice_shouldNotCrash() {
        // When
        service.start()
        service.start()
        
        // Then
        XCTAssertTrue(service.isRunning, "服务应该在运行")
    }
    
    /// 测试: 重复停止不应崩溃
    func test_stopTwice_shouldNotCrash() {
        // Given
        service.start()
        
        // When
        service.stop()
        service.stop()
        
        // Then
        XCTAssertFalse(service.isRunning, "服务应该已停止")
    }
    
    // MARK: - 测试: 应用列表
    
    /// 测试: 获取 Dock 应用列表
    func test_getDockApps_shouldReturnApps() {
        // When
        let apps = service.getDockApps()
        
        // Then
        XCTAssertFalse(apps.isEmpty, "应该有 Dock 应用")
        
        let hasFinder = apps.contains { $0.bundleIdentifier == "com.apple.finder" }
        XCTAssertTrue(hasFinder, "Finder 应该在 Dock 应用列表中")
        
        print("📱 Dock 应用 (\(apps.count) 个):")
        for app in apps {
            print("   - \(app.localizedName ?? "unknown")")
        }
    }
    
    // MARK: - 测试: 切换功能
    
    /// 测试: 切换 Finder
    func test_toggleFinder() {
        // Given
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else {
            XCTFail("Finder 应该在运行")
            return
        }
        
        // 确保 Finder 可见
        finder.unhide()
        finder.activate(options: [.activateIgnoringOtherApps])
        Thread.sleep(forTimeInterval: 0.2)
        
        let initialHidden = finder.isHidden
        print("📍 Finder 初始状态: isHidden=\(initialHidden)")
        
        // When: 第一次切换 (模拟在前台点击)
        service.toggleApp(finder)
        Thread.sleep(forTimeInterval: 0.3)
        
        print("📍 第一次切换后: isHidden=\(finder.isHidden)")
        
        // When: 第二次切换
        service.toggleApp(finder)
        Thread.sleep(forTimeInterval: 0.3)
        
        print("📍 第二次切换后: isHidden=\(finder.isHidden)")
        
        // 恢复初始状态
        if initialHidden {
            finder.hide()
        } else {
            finder.unhide()
            finder.activate(options: [.activateIgnoringOtherApps])
        }
    }
    
    /// 测试: 通过 bundle ID 切换
    func test_toggleByBundleId() {
        // When / Then - 不应崩溃
        service.toggleApp(bundleId: "com.apple.finder")
        Thread.sleep(forTimeInterval: 0.2)
        service.toggleApp(bundleId: "com.apple.finder")
    }
    
    /// 测试: 切换不存在的应用
    func test_toggleNonexistentApp_shouldNotCrash() {
        // When / Then - 不应崩溃
        service.toggleApp(bundleId: "com.nonexistent.app.12345")
    }
    
    // MARK: - 测试: 批量操作
    
    /// 测试: 隐藏所有应用
    func test_hideAllApps() {
        // When
        service.hideAllApps()
        
        // Then - 不应崩溃
        Thread.sleep(forTimeInterval: 0.3)
        
        // 恢复
        service.showAllApps()
    }
    
    // MARK: - 测试: 权限
    
    /// 测试: 权限检查
    func test_accessibilityPermission() {
        // When
        let hasPermission = service.hasAccessibilityPermission()
        
        // Then
        print("📍 辅助功能权限: \(hasPermission)")
    }
    
    // MARK: - 测试: 状态打印
    
    /// 测试: 打印状态
    func test_printStatus_shouldNotCrash() {
        // When / Then - 不应崩溃
        service.printStatus()
    }
    
    // MARK: - 场景测试: Windows 11 风格切换
    
    /// 场景测试: 完整的 Windows 11 风格切换流程
    func test_scenario_windows11StyleToggle() {
        print("\n🎬 场景测试: Windows 11 风格切换\n")
        
        // 1. 启动服务
        print("1️⃣ 启动服务")
        service.start()
        XCTAssertTrue(service.isRunning)
        
        // 2. 获取测试应用
        guard let testApp = service.getDockApps().first(where: { $0.bundleIdentifier == "com.apple.finder" }) else {
            print("⚠️ 找不到 Finder，跳过测试")
            return
        }
        print("2️⃣ 测试应用: \(testApp.localizedName ?? "unknown")")
        
        // 3. 确保应用可见并在前台
        print("3️⃣ 确保应用在前台")
        testApp.unhide()
        testApp.activate(options: [.activateIgnoringOtherApps])
        Thread.sleep(forTimeInterval: 0.3)
        
        // 4. 模拟点击（应用在前台）→ 应该隐藏
        print("4️⃣ 点击前台应用（期望隐藏）")
        // 直接调用 stateTracker 来模拟正确的场景
        service.stateTracker.performToggle(for: testApp, wasAlreadyFrontmost: true)
        Thread.sleep(forTimeInterval: 0.3)
        print("   结果: isHidden=\(testApp.isHidden), wasHiddenByUser=\(service.stateTracker.wasHiddenByUser(bundleId: "com.apple.finder"))")
        
        // 5. 再次点击（应用被隐藏）→ 应该显示
        print("5️⃣ 点击被隐藏的应用（期望显示）")
        service.stateTracker.performToggle(for: testApp, wasAlreadyFrontmost: false)
        Thread.sleep(forTimeInterval: 0.3)
        print("   结果: isHidden=\(testApp.isHidden), wasHiddenByUser=\(service.stateTracker.wasHiddenByUser(bundleId: "com.apple.finder"))")
        
        // 6. 停止服务
        print("6️⃣ 停止服务")
        service.stop()
        XCTAssertFalse(service.isRunning)
        
        print("\n✅ 场景测试完成\n")
    }
    
    /// 场景测试: 首次点击非前台应用不应隐藏
    func test_scenario_firstClickOnBackgroundApp() {
        print("\n🎬 场景测试: 首次点击非前台应用\n")
        
        service.start()
        
        guard let finder = service.getDockApps().first(where: { $0.bundleIdentifier == "com.apple.finder" }) else {
            print("⚠️ 找不到 Finder")
            return
        }
        
        // 确保 Finder 可见但不在前台（激活 TTDock 或其他应用）
        finder.unhide()
        Thread.sleep(forTimeInterval: 0.2)
        
        // 清除之前的状态
        service.stateTracker.clearHiddenState(bundleId: "com.apple.finder")
        
        // 模拟点击不在前台的应用
        print("点击不在前台的 Finder (wasAlreadyFrontmost=false)")
        service.stateTracker.performToggle(for: finder, wasAlreadyFrontmost: false)
        
        // 验证：不应该被标记为隐藏
        XCTAssertFalse(service.stateTracker.wasHiddenByUser(bundleId: "com.apple.finder"),
                       "首次点击非前台应用不应被标记为隐藏")
        
        service.stop()
        print("\n✅ 场景测试完成\n")
    }
}
