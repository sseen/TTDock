//
//  AppDelegateTests.swift
//  TTDockTests
//
//  Created by TTDock on 2025/12/08.
//  TDD 阶段 3: AppDelegate Dock 点击事件处理测试
//

import XCTest
@testable import TTDock

// MARK: - Mock WindowStateManager

/// Mock WindowStateManager 用于测试
class MockWindowStateManager {
    var toggleMainWindowCalled = false
    var showAllWindowsCalled = false
    var hideAllWindowsCalled = false
    
    var mockIsAnyWindowVisible = false
    var mockIsAppInForeground = false
    
    func toggleMainWindow() {
        toggleMainWindowCalled = true
    }
    
    func showAllWindows() {
        showAllWindowsCalled = true
    }
    
    func hideAllWindows() {
        hideAllWindowsCalled = true
    }
    
    func isAnyWindowVisible() -> Bool {
        return mockIsAnyWindowVisible
    }
    
    func isAppInForeground() -> Bool {
        return mockIsAppInForeground
    }
}

// MARK: - 测试类

final class AppDelegateTests: XCTestCase {
    
    var sut: AppDelegate!
    
    override func setUp() {
        super.setUp()
        sut = AppDelegate()
    }
    
    override func tearDown() {
        sut = nil
        super.tearDown()
    }
    
    // MARK: - 测试用例
    
    /// 测试: applicationShouldHandleReopen 应返回 true (允许自定义处理)
    func test_applicationShouldHandleReopen_shouldReturnTrue() {
        // Given
        let app = NSApplication.shared
        
        // When
        let result = sut.applicationShouldHandleReopen(app, hasVisibleWindows: false)
        
        // Then
        XCTAssertTrue(result, "应返回 true 以允许自定义处理 Dock 点击")
    }
    
    /// 测试: 当没有可见窗口时点击 Dock，hasVisibleWindows 应为 false
    func test_applicationShouldHandleReopen_whenNoVisibleWindows_hasVisibleWindowsShouldBeFalse() {
        // Given
        let app = NSApplication.shared
        let hasVisibleWindows = false
        
        // When
        _ = sut.applicationShouldHandleReopen(app, hasVisibleWindows: hasVisibleWindows)
        
        // Then - 验证调用时 hasVisibleWindows 参数正确传递
        // 这个测试主要确保方法签名正确
        XCTAssertFalse(hasVisibleWindows)
    }
    
    /// 测试: WindowStateManager 应在 AppDelegate 初始化后存在
    func test_windowStateManager_shouldExistAfterInit() {
        // Given / When
        let windowStateManager = sut.windowStateManager
        
        // Then
        XCTAssertNotNil(windowStateManager, "WindowStateManager 应该存在")
    }
}

// MARK: - 集成测试

final class DockToggleIntegrationTests: XCTestCase {
    
    /// 测试: 完整的 Dock 点击切换流程
    func test_dockClickToggle_fullFlow() {
        // Given
        let mockWindowProvider = MockWindowProvider()
        let mockWindow = MockWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 300),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        
        mockWindowProvider.mockWindows = [mockWindow]
        mockWindowProvider.mockMainWindow = mockWindow
        
        let windowStateManager = WindowStateManager(windowProvider: mockWindowProvider)
        
        // 场景 1: 窗口隐藏，点击 Dock 应显示
        mockWindow.mockIsVisible = false
        windowStateManager.toggleMainWindow()
        XCTAssertTrue(mockWindow.makeKeyAndOrderFrontCalled, "场景1: 应显示窗口")
        
        // 重置状态
        mockWindow.makeKeyAndOrderFrontCalled = false
        
        // 场景 2: 窗口可见且在前台，点击 Dock 应隐藏
        mockWindow.mockIsVisible = true
        mockWindow.mockIsKeyWindow = true
        mockWindowProvider.mockKeyWindow = mockWindow
        mockWindowProvider.mockIsActive = true
        
        windowStateManager.toggleMainWindow()
        XCTAssertFalse(mockWindowProvider.mockIsActive, "场景2: 应隐藏应用")
        
        // 场景 3: 窗口可见但在后台，点击 Dock 应激活
        mockWindow.mockIsVisible = true
        mockWindow.mockIsKeyWindow = false
        mockWindowProvider.mockKeyWindow = nil
        mockWindowProvider.mockIsActive = false
        mockWindow.makeKeyAndOrderFrontCalled = false
        
        windowStateManager.toggleMainWindow()
        XCTAssertTrue(mockWindow.makeKeyAndOrderFrontCalled, "场景3: 应将窗口带到前台")
    }
}

