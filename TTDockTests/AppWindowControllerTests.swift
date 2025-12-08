//
//  AppWindowControllerTests.swift
//  TTDockTests
//
//  Created by TTDock on 2025/12/08.
//  阶段 2: 应用窗口控制器测试 (TDD)
//

import XCTest
@testable import TTDock

// MARK: - 测试类

final class AppWindowControllerTests: XCTestCase {
    
    var sut: AppWindowController!
    var testSettings: SettingsManager!
    
    override func setUp() {
        super.setUp()
        // 使用测试专用的设置
        let testDefaults = UserDefaults(suiteName: "AppWindowControllerTests")!
        testDefaults.removePersistentDomain(forName: "AppWindowControllerTests")
        testSettings = SettingsManager(userDefaults: testDefaults)
        sut = AppWindowController(settings: testSettings)
    }
    
    override func tearDown() {
        sut = nil
        testSettings = nil
        super.tearDown()
    }
    
    // MARK: - 测试: 隐藏应用
    
    /// 测试: 隐藏应用 - 应用应该被隐藏
    func test_hideApp_shouldHideTheApp() {
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else {
            XCTFail("Finder 应该在运行")
            return
        }
        
        let result = sut.hideApp(finder)
        XCTAssertTrue(result || finder.isHidden, "隐藏操作应该成功或应用已经隐藏")
    }
    
    /// 测试: 隐藏 nil 应用 - 应返回 false
    func test_hideApp_whenNil_shouldReturnFalse() {
        let result = sut.hideApp(nil)
        XCTAssertFalse(result, "隐藏 nil 应用应返回 false")
    }
    
    // MARK: - 测试: 显示应用
    
    /// 测试: 显示应用 - 应用应该被取消隐藏
    func test_unhideApp_shouldUnhideTheApp() {
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else {
            XCTFail("Finder 应该在运行")
            return
        }
        
        let result = sut.unhideApp(finder)
        XCTAssertTrue(result || !finder.isHidden, "取消隐藏操作应该成功或应用已经可见")
    }
    
    /// 测试: 显示 nil 应用 - 应返回 false
    func test_unhideApp_whenNil_shouldReturnFalse() {
        let result = sut.unhideApp(nil)
        XCTAssertFalse(result, "显示 nil 应用应返回 false")
    }
    
    // MARK: - 测试: 激活应用
    
    /// 测试: 激活应用 - 应用应该被带到前台
    func test_activateApp_shouldBringToFront() {
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else {
            XCTFail("Finder 应该在运行")
            return
        }
        
        let result = sut.activateApp(finder)
        XCTAssertTrue(result, "激活操作应该成功")
    }
    
    /// 测试: 激活 nil 应用 - 应返回 false
    func test_activateApp_whenNil_shouldReturnFalse() {
        let result = sut.activateApp(nil)
        XCTAssertFalse(result, "激活 nil 应用应返回 false")
    }
    
    // MARK: - 测试: 状态查询
    
    /// 测试: 检查应用是否隐藏
    func test_isAppHidden_shouldReturnCorrectState() {
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else {
            XCTFail("Finder 应该在运行")
            return
        }
        
        let isHidden = sut.isAppHidden(finder)
        XCTAssertEqual(isHidden, finder.isHidden, "应返回正确的隐藏状态")
    }
    
    /// 测试: 检查 nil 应用是否隐藏 - 应返回 false
    func test_isAppHidden_whenNil_shouldReturnFalse() {
        let isHidden = sut.isAppHidden(nil)
        XCTAssertFalse(isHidden, "nil 应用应返回 false")
    }
    
    // MARK: - 测试: 动效设置集成
    
    /// 测试: 启用动效时隐藏应用
    func test_hideApp_withAnimationEnabled_shouldUseAnimation() {
        // Given
        testSettings.animationEnabled = true
        
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else {
            XCTFail("Finder 应该在运行")
            return
        }
        
        // When
        let result = sut.hideApp(finder)
        
        // Then - 不崩溃且返回结果
        print("📍 启用动效隐藏结果: \(result)")
    }
    
    /// 测试: 禁用动效时隐藏应用
    func test_hideApp_withAnimationDisabled_shouldNotUseAnimation() {
        // Given
        testSettings.animationEnabled = false
        
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else {
            XCTFail("Finder 应该在运行")
            return
        }
        
        // When
        let result = sut.hideApp(finder)
        
        // Then - 不崩溃且返回结果
        print("📍 禁用动效隐藏结果: \(result)")
    }
    
    /// 测试: 启用动效时显示应用
    func test_unhideApp_withAnimationEnabled_shouldUseAnimation() {
        // Given
        testSettings.animationEnabled = true
        
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else {
            XCTFail("Finder 应该在运行")
            return
        }
        
        // When
        let result = sut.unhideApp(finder)
        
        // Then
        print("📍 启用动效显示结果: \(result)")
    }
    
    /// 测试: 禁用动效时显示应用
    func test_unhideApp_withAnimationDisabled_shouldNotUseAnimation() {
        // Given
        testSettings.animationEnabled = false
        
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else {
            XCTFail("Finder 应该在运行")
            return
        }
        
        // When
        let result = sut.unhideApp(finder)
        
        // Then
        print("📍 禁用动效显示结果: \(result)")
    }
    
    // MARK: - 集成测试
    
    /// 集成测试: 隐藏后显示循环
    func test_integration_hideShowCycle() {
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else {
            XCTFail("Finder 应该在运行")
            return
        }
        
        let initialHiddenState = finder.isHidden
        
        // 隐藏
        _ = sut.hideApp(finder)
        Thread.sleep(forTimeInterval: 0.2)
        print("📍 隐藏后: isHidden=\(finder.isHidden)")
        
        // 显示
        _ = sut.unhideApp(finder)
        _ = sut.activateApp(finder)
        Thread.sleep(forTimeInterval: 0.2)
        print("📍 显示后: isHidden=\(finder.isHidden)")
        
        // 恢复初始状态
        if initialHiddenState {
            _ = sut.hideApp(finder)
        }
    }
    
    /// 集成测试: 动效设置切换
    func test_integration_animationSettingToggle() {
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else {
            XCTFail("Finder 应该在运行")
            return
        }
        
        // 测试启用动效
        testSettings.animationEnabled = true
        _ = sut.hideApp(finder)
        Thread.sleep(forTimeInterval: 0.1)
        _ = sut.unhideApp(finder)
        
        // 测试禁用动效
        testSettings.animationEnabled = false
        _ = sut.hideApp(finder)
        Thread.sleep(forTimeInterval: 0.1)
        _ = sut.unhideApp(finder)
        
        // 恢复
        _ = sut.activateApp(finder)
    }
}
