//
//  RunningAppsManagerTests.swift
//  TTDockTests
//
//  Created by TTDock on 2025/12/08.
//  阶段 1: 运行中应用管理器测试 (TDD - Red Phase)
//

import XCTest
@testable import TTDock

// MARK: - Mock 对象

/// Mock NSWorkspace 用于测试
class MockWorkspaceProvider: WorkspaceProviding {
    var mockRunningApplications: [NSRunningApplication] = []
    
    var runningApplications: [NSRunningApplication] {
        return mockRunningApplications
    }
}

// MARK: - 测试类

final class RunningAppsManagerTests: XCTestCase {
    
    var sut: RunningAppsManager!
    var mockWorkspace: MockWorkspaceProvider!
    
    override func setUp() {
        super.setUp()
        mockWorkspace = MockWorkspaceProvider()
        sut = RunningAppsManager(workspaceProvider: mockWorkspace)
    }
    
    override func tearDown() {
        sut = nil
        mockWorkspace = nil
        super.tearDown()
    }
    
    // MARK: - 测试: 获取运行中应用
    
    /// 测试: 当没有运行应用时，应返回空数组
    func test_getRunningApps_whenNoApps_shouldReturnEmptyArray() {
        // Given
        mockWorkspace.mockRunningApplications = []
        
        // When
        let apps = sut.getDockApps()
        
        // Then
        XCTAssertTrue(apps.isEmpty, "当没有运行应用时应返回空数组")
    }
    
    /// 测试: 应排除后台应用（无 UI 的应用）
    func test_getRunningApps_shouldExcludeBackgroundApps() {
        // 这个测试需要真实的 NSRunningApplication
        // 在集成测试中验证
    }
    
    /// 测试: 应包含有 UI 的普通应用
    func test_getRunningApps_shouldIncludeRegularApps() {
        // 这个测试需要真实的 NSRunningApplication
        // 在集成测试中验证
    }
    
    // MARK: - 测试: 查找应用
    
    /// 测试: 通过 bundle ID 查找应用 - 找到时返回应用
    func test_findApp_whenAppExists_shouldReturnApp() {
        // 使用真实的工作区来测试
        let realManager = RunningAppsManager()
        
        // Finder 应该总是在运行
        let finder = realManager.findApp(bundleIdentifier: "com.apple.finder")
        
        XCTAssertNotNil(finder, "应该能找到 Finder")
        XCTAssertEqual(finder?.bundleIdentifier, "com.apple.finder")
    }
    
    /// 测试: 通过 bundle ID 查找应用 - 找不到时返回 nil
    func test_findApp_whenAppNotExists_shouldReturnNil() {
        // Given
        let realManager = RunningAppsManager()
        
        // When
        let app = realManager.findApp(bundleIdentifier: "com.nonexistent.app.12345")
        
        // Then
        XCTAssertNil(app, "找不到应用时应返回 nil")
    }
    
    // MARK: - 集成测试: 真实环境
    
    /// 集成测试: 使用真实 NSWorkspace 获取应用
    func test_integration_getRealRunningApps() {
        // Given
        let realManager = RunningAppsManager()
        
        // When
        let apps = realManager.getDockApps()
        
        // Then
        // 至少应该有 Finder 在运行
        XCTAssertFalse(apps.isEmpty, "应该有至少一个运行中的应用")
        
        // 验证返回的都是有 UI 的应用
        for app in apps {
            XCTAssertNotEqual(app.activationPolicy, .prohibited, 
                              "不应包含后台应用: \(app.localizedName ?? "unknown")")
        }
        
        print("📱 当前 Dock 应用列表:")
        for app in apps {
            print("   - \(app.localizedName ?? "unknown") (\(app.bundleIdentifier ?? "no-id"))")
        }
    }
    
    /// 集成测试: Finder 应该在 Dock 应用列表中
    func test_integration_finderShouldBeInDockApps() {
        // Given
        let realManager = RunningAppsManager()
        
        // When
        let apps = realManager.getDockApps()
        
        // Then
        let finderExists = apps.contains { $0.bundleIdentifier == "com.apple.finder" }
        XCTAssertTrue(finderExists, "Finder 应该在 Dock 应用列表中")
    }
}




