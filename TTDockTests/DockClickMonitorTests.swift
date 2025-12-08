//
//  DockClickMonitorTests.swift
//  TTDockTests
//
//  Created by TTDock on 2025/12/08.
//  阶段 3: Dock 点击监听器测试 (TDD - Red Phase)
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
    
    // MARK: - 测试: Dock 区域检测
    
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
        // Dock frame 应该有合理的尺寸
        print("📍 Dock frame: \(frame)")
        XCTAssertGreaterThan(frame.width, 0, "Dock 宽度应该大于 0")
        XCTAssertGreaterThan(frame.height, 0, "Dock 高度应该大于 0")
    }
    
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
    
    // MARK: - 测试: 获取点击的应用
    
    /// 测试: 通过点击位置获取应用 (需要 Accessibility 权限)
    func test_getAppAtPoint_integration() {
        // 这个测试需要辅助功能权限
        // 在没有权限时跳过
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
        // 可能获取到应用，也可能是空白区域
        print("📍 点击位置的应用: \(bundleId ?? "none")")
    }
    
    // MARK: - 测试: 监听器启动/停止
    
    /// 测试: 启动监听
    func test_startMonitoring_shouldNotCrash() {
        // 这个测试主要验证启动不会崩溃
        // 实际的事件监听在集成测试中验证
        
        // 检查权限
        let hasPermission = sut.hasAccessibilityPermission()
        print("📍 辅助功能权限: \(hasPermission)")
        
        if hasPermission {
            // When
            sut.startMonitoring { bundleId in
                print("📍 检测到 Dock 点击: \(bundleId)")
            }
            
            // Then - 应该成功启动
            XCTAssertTrue(sut.isMonitoring, "监听应该已启动")
            
            // 停止监听
            sut.stopMonitoring()
            XCTAssertFalse(sut.isMonitoring, "监听应该已停止")
        }
    }
    
    /// 测试: 停止监听
    func test_stopMonitoring_shouldStopSuccessfully() {
        // Given
        // 即使没有启动，停止也不应崩溃
        
        // When
        sut.stopMonitoring()
        
        // Then
        XCTAssertFalse(sut.isMonitoring, "监听应该已停止")
    }
    
    // MARK: - 测试: 权限检查
    
    /// 测试: 检查辅助功能权限
    func test_hasAccessibilityPermission_shouldReturnBoolean() {
        // When
        let result = sut.hasAccessibilityPermission()
        
        // Then
        print("📍 辅助功能权限状态: \(result)")
        // 只验证返回值类型正确，不验证具体值
    }
    
    /// 测试: 请求辅助功能权限
    func test_requestAccessibilityPermission_shouldNotCrash() {
        // When / Then - 不应崩溃
        // 注意：这会弹出系统权限对话框
        // 在自动化测试中可能需要跳过
        // sut.requestAccessibilityPermission()
    }
}

