//
//  DockClickMonitorTests.swift
//  TTDockTests
//
//  Created by TTDock on 2025/12/08.
//  阶段 3: Dock 点击监听器测试 (TDD)
//

import XCTest
@testable import TTDock

// MARK: - 测试类

final class DockClickMonitorTests: XCTestCase {
    
    var sut: DockClickMonitor!
    
    override func setUp() {
        super.setUp()
        sut = DockClickMonitor()
    }
    
    override func tearDown() {
        sut.stopMonitoring()
        sut = nil
        super.tearDown()
    }
    
    // MARK: - 测试: Dock 进程检测
    
    /// 测试: 获取 Dock 进程
    func test_getDockProcess_shouldReturnDockApp() {
        // When
        let dockApp = sut.getDockProcess()
        
        // Then
        XCTAssertNotNil(dockApp, "应该能找到 Dock 进程")
        XCTAssertEqual(dockApp?.bundleIdentifier, "com.apple.dock", "Bundle ID 应该是 com.apple.dock")
    }
    
    /// 测试: 获取 Dock frame（位置和大小）
    func test_getDockFrame_shouldReturnValidFrame() {
        // When
        let frame = sut.getDockFrame()
        
        // Then
        print("📍 Dock frame: \(frame)")
        XCTAssertGreaterThan(frame.width, 0, "Dock 宽度应该大于 0")
        XCTAssertGreaterThan(frame.height, 0, "Dock 高度应该大于 0")
    }
    
    // MARK: - 测试: Dock 区域检测
    
    /// 测试: 检测点击是否在 Dock 区域
    func test_isPointInDock_whenInDock_shouldReturnTrue() {
        // Given
        let dockFrame = sut.getDockFrame()
        let pointInDock = CGPoint(
            x: dockFrame.midX,
            y: dockFrame.midY
        )
        
        // When
        let result = sut.isPointInDock(pointInDock)
        
        // Then
        XCTAssertTrue(result, "Dock 区域内的点应返回 true")
    }
    
    /// 测试: 检测点击是否在 Dock 区域外
    func test_isPointInDock_whenOutsideDock_shouldReturnFalse() {
        // Given - 屏幕左上角，应该不在 Dock 区域
        let pointOutside = CGPoint(x: 10, y: 10)
        
        // When
        let result = sut.isPointInDock(pointOutside)
        
        // Then
        XCTAssertFalse(result, "Dock 区域外的点应返回 false")
    }
    
    // MARK: - 测试: 权限检查
    
    /// 测试: 检查辅助功能权限
    func test_hasAccessibilityPermission_shouldReturnBoolean() {
        // When
        let result = sut.hasAccessibilityPermission()
        
        // Then
        print("📍 辅助功能权限状态: \(result)")
        // 只验证返回值类型正确
    }
    
    // MARK: - 测试: 监听器启动/停止
    
    /// 测试: 启动监听（需要辅助功能权限）
    func test_startMonitoring_withPermission_shouldStart() {
        guard sut.hasAccessibilityPermission() else {
            print("⚠️ 跳过测试: 需要辅助功能权限")
            return
        }
        
        // Given
        var receivedBundleId: String?
        var receivedWasAlreadyFrontmost: Bool?
        
        // When
        sut.startMonitoring { bundleId, wasAlreadyFrontmost in
            receivedBundleId = bundleId
            receivedWasAlreadyFrontmost = wasAlreadyFrontmost
            print("📍 回调: bundleId=\(bundleId), wasAlreadyFrontmost=\(wasAlreadyFrontmost)")
        }
        
        // Then
        XCTAssertTrue(sut.isMonitoring, "监听应该已启动")
        
        // Cleanup
        sut.stopMonitoring()
        XCTAssertFalse(sut.isMonitoring, "监听应该已停止")
    }
    
    /// 测试: 停止监听
    func test_stopMonitoring_shouldStopSuccessfully() {
        // Given - 即使没有启动，停止也不应崩溃
        
        // When
        sut.stopMonitoring()
        
        // Then
        XCTAssertFalse(sut.isMonitoring, "监听应该已停止")
    }
    
    /// 测试: 重复启动不应崩溃
    func test_startMonitoring_twice_shouldNotCrash() {
        guard sut.hasAccessibilityPermission() else {
            print("⚠️ 跳过测试: 需要辅助功能权限")
            return
        }
        
        // When
        sut.startMonitoring { _, _ in }
        sut.startMonitoring { _, _ in }
        
        // Then
        XCTAssertTrue(sut.isMonitoring, "监听应该在运行")
        
        sut.stopMonitoring()
    }
    
    /// 测试: 重复停止不应崩溃
    func test_stopMonitoring_twice_shouldNotCrash() {
        // When
        sut.stopMonitoring()
        sut.stopMonitoring()
        
        // Then
        XCTAssertFalse(sut.isMonitoring, "监听应该已停止")
    }
    
    // MARK: - 测试: 回调参数
    
    /// 测试: 回调应包含正确的参数类型
    func test_clickHandler_shouldReceiveCorrectParameters() {
        // 这个测试验证回调签名
        // ClickHandler = (String, Bool) -> Void
        // 第一个参数: bundleId
        // 第二个参数: wasAlreadyFrontmost
        
        var callbackCalled = false
        var receivedBundleId: String = ""
        var receivedWasAlreadyFrontmost: Bool = false
        
        let handler: DockClickMonitor.ClickHandler = { bundleId, wasAlreadyFrontmost in
            callbackCalled = true
            receivedBundleId = bundleId
            receivedWasAlreadyFrontmost = wasAlreadyFrontmost
        }
        
        // 模拟调用
        handler("com.test.app", true)
        
        // Then
        XCTAssertTrue(callbackCalled, "回调应该被调用")
        XCTAssertEqual(receivedBundleId, "com.test.app", "bundleId 应该正确传递")
        XCTAssertTrue(receivedWasAlreadyFrontmost, "wasAlreadyFrontmost 应该正确传递")
    }
    
    // MARK: - 测试: 应用检测（需要权限）
    
    /// 测试: 通过点击位置获取应用 (需要 Accessibility 权限)
    func test_getAppAtPoint_integration() {
        guard sut.hasAccessibilityPermission() else {
            print("⚠️ 跳过测试: 需要辅助功能权限")
            return
        }
        
        // Given
        let dockFrame = sut.getDockFrame()
        let pointInDock = CGPoint(
            x: dockFrame.midX,
            y: dockFrame.midY
        )
        
        // When
        let bundleId = sut.getAppBundleIdAtPoint(pointInDock)
        
        // Then
        print("📍 点击位置的应用: \(bundleId ?? "none")")
        // 可能获取到应用，也可能是空白区域
    }
}
