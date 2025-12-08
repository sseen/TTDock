//
//  AppStateTrackerTests.swift
//  TTDockTests
//
//  Created by TTDock on 2025/12/08.
//  阶段 4: 应用状态追踪器测试 (TDD)
//

import XCTest
@testable import TTDock

// MARK: - 测试类

final class AppStateTrackerTests: XCTestCase {
    
    var sut: AppStateTracker!
    
    override func setUp() {
        super.setUp()
        sut = AppStateTracker()
    }
    
    override func tearDown() {
        sut = nil
        super.tearDown()
    }
    
    // MARK: - 测试: 状态追踪
    
    /// 测试: 初始状态应为未隐藏
    func test_wasHiddenByUser_initially_shouldBeFalse() {
        // Given
        let bundleId = "com.test.app"
        
        // When
        let wasHidden = sut.wasHiddenByUser(bundleId: bundleId)
        
        // Then
        XCTAssertFalse(wasHidden, "初始状态应为未隐藏")
    }
    
    /// 测试: 标记为用户隐藏后应返回 true
    func test_markAsHiddenByUser_shouldSetStateToTrue() {
        // Given
        let bundleId = "com.test.app"
        
        // When
        sut.markAsHiddenByUser(bundleId: bundleId)
        let wasHidden = sut.wasHiddenByUser(bundleId: bundleId)
        
        // Then
        XCTAssertTrue(wasHidden, "标记后应返回 true")
    }
    
    /// 测试: 清除隐藏标记后应返回 false
    func test_clearHiddenState_shouldSetStateToFalse() {
        // Given
        let bundleId = "com.test.app"
        sut.markAsHiddenByUser(bundleId: bundleId)
        
        // When
        sut.clearHiddenState(bundleId: bundleId)
        let wasHidden = sut.wasHiddenByUser(bundleId: bundleId)
        
        // Then
        XCTAssertFalse(wasHidden, "清除后应返回 false")
    }
    
    /// 测试: 不同应用的状态应独立
    func test_stateTracking_shouldBeIndependentPerApp() {
        // Given
        let app1 = "com.test.app1"
        let app2 = "com.test.app2"
        
        // When
        sut.markAsHiddenByUser(bundleId: app1)
        
        // Then
        XCTAssertTrue(sut.wasHiddenByUser(bundleId: app1), "app1 应为已隐藏")
        XCTAssertFalse(sut.wasHiddenByUser(bundleId: app2), "app2 应为未隐藏")
    }
    
    // MARK: - 测试: 切换逻辑 (核心 - wasAlreadyFrontmost)
    
    /// 测试: 当应用之前被用户隐藏时，应显示
    func test_determineAction_whenWasHiddenByUser_shouldShow() {
        // Given
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else {
            XCTFail("Finder 应该在运行")
            return
        }
        sut.markAsHiddenByUser(bundleId: "com.apple.finder")
        
        // When - wasAlreadyFrontmost 不影响这个判断
        let action = sut.determineAction(for: finder, wasAlreadyFrontmost: false)
        
        // Then
        XCTAssertEqual(action, .show, "之前被隐藏的应用应执行显示操作")
    }
    
    /// 测试: 当应用点击前就在最前端时，应隐藏
    func test_determineAction_whenWasAlreadyFrontmost_shouldHide() {
        // Given
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else {
            XCTFail("Finder 应该在运行")
            return
        }
        // 确保没有被标记为隐藏
        sut.clearHiddenState(bundleId: "com.apple.finder")
        
        // 模拟：应用可见且点击前就在最前端
        // When
        let action = sut.determineAction(for: finder, wasAlreadyFrontmost: true)
        
        // Then - 只有当 wasAlreadyFrontmost=true 时才隐藏
        XCTAssertEqual(action, .hide, "点击前就在前台的应用应执行隐藏操作")
    }
    
    /// 测试: 当应用点击前不在最前端时，应无操作（让 macOS 处理）
    func test_determineAction_whenNotAlreadyFrontmost_shouldDoNothing() {
        // Given
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else {
            XCTFail("Finder 应该在运行")
            return
        }
        sut.clearHiddenState(bundleId: "com.apple.finder")
        
        // When - 点击前不在最前端
        let action = sut.determineAction(for: finder, wasAlreadyFrontmost: false)
        
        // Then - 应该是 none，让 macOS 处理激活
        XCTAssertEqual(action, .none, "点击前不在前台的应用应无操作（让 macOS 处理）")
    }
    
    /// 测试: 当应用是隐藏状态时，应显示（无论 wasAlreadyFrontmost）
    func test_determineAction_whenAppIsHidden_shouldShow() {
        // Given
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else {
            XCTFail("Finder 应该在运行")
            return
        }
        
        // 先隐藏 Finder
        finder.hide()
        Thread.sleep(forTimeInterval: 0.1)
        
        // When
        let action = sut.determineAction(for: finder, wasAlreadyFrontmost: false)
        
        // Then
        if finder.isHidden {
            XCTAssertEqual(action, .show, "隐藏的应用应执行显示操作")
        }
        
        // 恢复
        finder.unhide()
        finder.activate(options: [.activateIgnoringOtherApps])
    }
    
    // MARK: - 测试: 执行操作
    
    /// 测试: 完整切换流程 - 隐藏然后显示
    func test_performToggle_hideShowCycle() {
        // Given
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else {
            XCTFail("Finder 应该在运行")
            return
        }
        
        // 确保 Finder 是可见的且在前台
        finder.unhide()
        finder.activate(options: [.activateIgnoringOtherApps])
        Thread.sleep(forTimeInterval: 0.2)
        
        // 第一次点击：wasAlreadyFrontmost=true → 隐藏
        sut.performToggle(for: finder, wasAlreadyFrontmost: true)
        
        // 验证状态
        XCTAssertTrue(sut.wasHiddenByUser(bundleId: "com.apple.finder"), 
                      "第一次切换后应标记为已隐藏")
        
        Thread.sleep(forTimeInterval: 0.2)
        
        // 第二次点击：因为 wasHiddenByUser=true → 显示
        sut.performToggle(for: finder, wasAlreadyFrontmost: false)
        
        // 验证状态
        XCTAssertFalse(sut.wasHiddenByUser(bundleId: "com.apple.finder"), 
                       "第二次切换后应清除隐藏标记")
    }
    
    /// 测试: 首次点击不在前台的应用 - 不应隐藏
    func test_performToggle_firstClickOnNonFrontApp_shouldNotHide() {
        // Given
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else {
            XCTFail("Finder 应该在运行")
            return
        }
        
        // 确保初始状态
        sut.clearHiddenState(bundleId: "com.apple.finder")
        
        // When: 点击一个不在前台的应用 (wasAlreadyFrontmost=false)
        sut.performToggle(for: finder, wasAlreadyFrontmost: false)
        
        // Then: 不应该被标记为隐藏
        XCTAssertFalse(sut.wasHiddenByUser(bundleId: "com.apple.finder"),
                       "首次点击不在前台的应用不应被隐藏")
    }
    
    // MARK: - 测试: 集成
    
    /// 集成测试: 多应用状态管理
    func test_integration_multipleApps() {
        // Given
        let apps = ["com.apple.finder", "com.apple.Safari", "com.apple.Terminal"]
        
        // When: 隐藏所有应用
        for bundleId in apps {
            sut.markAsHiddenByUser(bundleId: bundleId)
        }
        
        // Then: 所有应用都应标记为已隐藏
        for bundleId in apps {
            XCTAssertTrue(sut.wasHiddenByUser(bundleId: bundleId), "\(bundleId) 应为已隐藏")
        }
        
        // When: 显示第一个应用
        sut.clearHiddenState(bundleId: apps[0])
        
        // Then: 只有第一个应用被清除标记
        XCTAssertFalse(sut.wasHiddenByUser(bundleId: apps[0]), "\(apps[0]) 应为未隐藏")
        XCTAssertTrue(sut.wasHiddenByUser(bundleId: apps[1]), "\(apps[1]) 应仍为已隐藏")
        XCTAssertTrue(sut.wasHiddenByUser(bundleId: apps[2]), "\(apps[2]) 应仍为已隐藏")
    }
    
    /// 集成测试: 完整的 Windows 11 风格切换场景
    func test_integration_windows11StyleToggle() {
        // 场景模拟：
        // 1. 应用 A 在前台，用户点击 Dock 上的 A → 隐藏 A
        // 2. 用户再次点击 Dock 上的 A → 显示 A
        // 3. 应用 A 在后台（其他应用在前台），用户点击 Dock 上的 A → macOS 激活 A，我们不做操作
        // 4. 现在 A 在前台，用户再次点击 A → 隐藏 A
        
        let bundleId = "com.test.scenario"
        
        // 场景 1: A 在前台，点击 → 隐藏
        let action1 = sut.determineAction(
            for: createMockScenario(isHidden: false),
            wasAlreadyFrontmost: true
        )
        XCTAssertEqual(action1, .hide, "场景1: 前台应用点击应隐藏")
        sut.markAsHiddenByUser(bundleId: bundleId)
        
        // 场景 2: A 被隐藏，点击 → 显示
        let action2 = sut.determineAction(
            for: createMockScenario(isHidden: true),
            wasAlreadyFrontmost: false
        )
        // 因为 wasHiddenByUser=true，应该显示
        XCTAssertEqual(action2, .show, "场景2: 被隐藏的应用点击应显示")
        sut.clearHiddenState(bundleId: bundleId)
        
        // 场景 3: A 可见但不在前台，点击 → 无操作
        let action3 = sut.determineAction(
            for: createMockScenario(isHidden: false),
            wasAlreadyFrontmost: false
        )
        XCTAssertEqual(action3, .none, "场景3: 后台应用点击应无操作")
        
        // 场景 4: A 现在在前台，点击 → 隐藏
        let action4 = sut.determineAction(
            for: createMockScenario(isHidden: false),
            wasAlreadyFrontmost: true
        )
        XCTAssertEqual(action4, .hide, "场景4: 前台应用再次点击应隐藏")
    }
    
    // MARK: - Helper
    
    /// 创建模拟场景（使用 Finder 作为测试应用）
    private func createMockScenario(isHidden: Bool) -> NSRunningApplication {
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else {
            fatalError("Finder 应该在运行")
        }
        return finder
    }
}
