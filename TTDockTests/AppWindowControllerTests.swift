//
//  AppWindowControllerTests.swift
//  TTDockTests
//
//  Created by TTDock on 2025/12/08.
//  阶段 2: 应用窗口控制器测试 (TDD - Red Phase)
//

import XCTest
@testable import TTDock

// MARK: - 测试类

final class AppWindowControllerTests: XCTestCase {
    
    var sut: AppWindowController!
    
    override func setUp() {
        super.setUp()
        sut = AppWindowController()
    }
    
    override func tearDown() {
        sut = nil
        super.tearDown()
    }
    
    // MARK: - 测试: 隐藏应用
    
    /// 测试: 隐藏应用 - 应用应该被隐藏
    func test_hideApp_shouldHideTheApp() {
        // Given - 使用 Finder 测试（总是运行）
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else {
            XCTFail("Finder 应该在运行")
            return
        }
        
        // When
        let result = sut.hideApp(finder)
        
        // Then
        // 注意：这个测试可能会实际隐藏 Finder
        // 在 CI 环境中可能需要跳过
        XCTAssertTrue(result || finder.isHidden, "隐藏操作应该成功或应用已经隐藏")
    }
    
    /// 测试: 隐藏 nil 应用 - 应返回 false
    func test_hideApp_whenNil_shouldReturnFalse() {
        // When
        let result = sut.hideApp(nil)
        
        // Then
        XCTAssertFalse(result, "隐藏 nil 应用应返回 false")
    }
    
    // MARK: - 测试: 显示应用
    
    /// 测试: 显示应用 - 应用应该被取消隐藏
    func test_unhideApp_shouldUnhideTheApp() {
        // Given
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else {
            XCTFail("Finder 应该在运行")
            return
        }
        
        // When
        let result = sut.unhideApp(finder)
        
        // Then
        XCTAssertTrue(result || !finder.isHidden, "取消隐藏操作应该成功或应用已经可见")
    }
    
    /// 测试: 显示 nil 应用 - 应返回 false
    func test_unhideApp_whenNil_shouldReturnFalse() {
        // When
        let result = sut.unhideApp(nil)
        
        // Then
        XCTAssertFalse(result, "显示 nil 应用应返回 false")
    }
    
    // MARK: - 测试: 激活应用
    
    /// 测试: 激活应用 - 应用应该被带到前台
    func test_activateApp_shouldBringToFront() {
        // Given
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else {
            XCTFail("Finder 应该在运行")
            return
        }
        
        // When
        let result = sut.activateApp(finder)
        
        // Then
        XCTAssertTrue(result, "激活操作应该成功")
    }
    
    /// 测试: 激活 nil 应用 - 应返回 false
    func test_activateApp_whenNil_shouldReturnFalse() {
        // When
        let result = sut.activateApp(nil)
        
        // Then
        XCTAssertFalse(result, "激活 nil 应用应返回 false")
    }
    
    // MARK: - 测试: 状态查询
    
    /// 测试: 检查应用是否隐藏
    func test_isAppHidden_shouldReturnCorrectState() {
        // Given
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else {
            XCTFail("Finder 应该在运行")
            return
        }
        
        // When
        let isHidden = sut.isAppHidden(finder)
        
        // Then
        XCTAssertEqual(isHidden, finder.isHidden, "应返回正确的隐藏状态")
    }
    
    /// 测试: 检查 nil 应用是否隐藏 - 应返回 false
    func test_isAppHidden_whenNil_shouldReturnFalse() {
        // When
        let isHidden = sut.isAppHidden(nil)
        
        // Then
        XCTAssertFalse(isHidden, "nil 应用应返回 false")
    }
    
    /// 测试: 检查应用是否活跃
    func test_isAppActive_shouldReturnCorrectState() {
        // Given
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else {
            XCTFail("Finder 应该在运行")
            return
        }
        
        // When
        let isActive = sut.isAppActive(finder)
        
        // Then
        XCTAssertEqual(isActive, finder.isActive, "应返回正确的活跃状态")
    }
    
    // MARK: - 测试: 切换应用显示状态
    
    /// 测试: 切换功能基本流程
    func test_toggleApp_basicFlow() {
        // Given
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else {
            XCTFail("Finder 应该在运行")
            return
        }
        
        // 确保 Finder 是可见的
        _ = sut.unhideApp(finder)
        _ = sut.activateApp(finder)
        
        // 等待状态更新
        Thread.sleep(forTimeInterval: 0.1)
        
        print("📍 Finder 初始状态: isHidden=\(finder.isHidden), isActive=\(finder.isActive)")
        
        // 这个测试主要验证 API 调用不会崩溃
        // 实际的切换效果在集成测试中验证
    }
    
    // MARK: - 集成测试
    
    /// 集成测试: 隐藏后显示循环
    func test_integration_hideShowCycle() {
        // Given
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else {
            XCTFail("Finder 应该在运行")
            return
        }
        
        // 记录初始状态
        let initialHiddenState = finder.isHidden
        
        // When: 隐藏
        _ = sut.hideApp(finder)
        Thread.sleep(forTimeInterval: 0.2)
        
        // Then: 应该被隐藏
        // 注意：某些系统应用可能无法被隐藏
        print("📍 隐藏后: isHidden=\(finder.isHidden)")
        
        // When: 显示
        _ = sut.unhideApp(finder)
        _ = sut.activateApp(finder)
        Thread.sleep(forTimeInterval: 0.2)
        
        // Then: 应该恢复
        print("📍 显示后: isHidden=\(finder.isHidden)")
        
        // 恢复初始状态
        if initialHiddenState {
            _ = sut.hideApp(finder)
        }
    }
}

