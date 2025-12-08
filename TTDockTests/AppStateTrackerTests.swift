//
//  AppStateTrackerTests.swift
//  TTDockTests
//
//  Created by TTDock on 2025/12/08.
//  阶段 4: 应用状态追踪器测试 (TDD - Red Phase)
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
    
    // MARK: - 测试: 切换逻辑
    
    /// 测试: 切换隐藏应用 - 应显示
    func test_toggleApp_whenHidden_shouldShow() {
        // Given
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else {
            XCTFail("Finder 应该在运行")
            return
        }
        
        // 标记为已隐藏
        sut.markAsHiddenByUser(bundleId: "com.apple.finder")
        
        // When
        let action = sut.determineAction(for: finder)
        
        // Then
        XCTAssertEqual(action, .show, "隐藏的应用应执行显示操作")
    }
    
    /// 测试: 切换活跃应用 - 应隐藏
    func test_toggleApp_whenActiveAndFront_shouldHide() {
        // Given
        // 创建一个模拟的活跃状态
        let bundleId = "com.test.activeapp"
        
        // When
        let action = sut.determineAction(
            bundleId: bundleId,
            isHidden: false,
            isActive: true,
            wasHiddenByUser: false
        )
        
        // Then
        XCTAssertEqual(action, .hide, "活跃的应用应执行隐藏操作")
    }
    
    /// 测试: 切换可见但非活跃应用 - 应激活
    func test_toggleApp_whenVisibleButNotActive_shouldActivate() {
        // Given
        let bundleId = "com.test.inactiveapp"
        
        // When
        let action = sut.determineAction(
            bundleId: bundleId,
            isHidden: false,
            isActive: false,
            wasHiddenByUser: false
        )
        
        // Then
        XCTAssertEqual(action, .activate, "非活跃的可见应用应执行激活操作")
    }
    
    // MARK: - 测试: 执行操作
    
    /// 测试: 执行切换操作 - 完整流程
    func test_performToggle_fullCycle() {
        // Given
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else {
            XCTFail("Finder 应该在运行")
            return
        }
        
        // 确保 Finder 是可见的
        finder.unhide()
        finder.activate(options: [.activateIgnoringOtherApps])
        
        Thread.sleep(forTimeInterval: 0.2)
        
        // 第一次切换：隐藏
        sut.performToggle(for: finder)
        
        // 验证状态
        XCTAssertTrue(sut.wasHiddenByUser(bundleId: "com.apple.finder"), 
                      "第一次切换后应标记为已隐藏")
        
        // 等待状态更新
        Thread.sleep(forTimeInterval: 0.2)
        
        // 第二次切换：显示
        sut.performToggle(for: finder)
        
        // 验证状态
        XCTAssertFalse(sut.wasHiddenByUser(bundleId: "com.apple.finder"), 
                       "第二次切换后应清除隐藏标记")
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
}

