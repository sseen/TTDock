//
//  WindowStateManagerTests.swift
//  TTDockTests
//
//  Created by TTDock on 2025/12/08.
//  TDD 阶段 2: 窗口状态管理器测试
//

import XCTest
@testable import TTDock

// MARK: - Mock 对象

/// Mock NSWindow 用于测试
class MockWindow: NSWindow {
    var mockIsVisible: Bool = false
    var mockIsKeyWindow: Bool = false
    var mockIsMainWindow: Bool = false
    
    var orderFrontCalled = false
    var orderOutCalled = false
    var makeKeyAndOrderFrontCalled = false
    
    override var isVisible: Bool {
        return mockIsVisible
    }
    
    override var isKeyWindow: Bool {
        return mockIsKeyWindow
    }
    
    override var isMainWindow: Bool {
        return mockIsMainWindow
    }
    
    override func orderFront(_ sender: Any?) {
        orderFrontCalled = true
        mockIsVisible = true
    }
    
    override func orderOut(_ sender: Any?) {
        orderOutCalled = true
        mockIsVisible = false
    }
    
    override func makeKeyAndOrderFront(_ sender: Any?) {
        makeKeyAndOrderFrontCalled = true
        mockIsVisible = true
        mockIsKeyWindow = true
    }
}

/// Mock WindowProvider 协议实现
class MockWindowProvider: WindowProviding {
    var mockWindows: [NSWindow] = []
    var mockMainWindow: NSWindow?
    var mockKeyWindow: NSWindow?
    var mockIsActive: Bool = true
    
    var windows: [NSWindow] {
        return mockWindows
    }
    
    var mainWindow: NSWindow? {
        return mockMainWindow
    }
    
    var keyWindow: NSWindow? {
        return mockKeyWindow
    }
    
    var isActive: Bool {
        return mockIsActive
    }
    
    func activate(ignoringOtherApps flag: Bool) {
        mockIsActive = true
    }
    
    func hide(_ sender: Any?) {
        mockIsActive = false
    }
}

// MARK: - 测试类

final class WindowStateManagerTests: XCTestCase {
    
    var sut: WindowStateManager!
    var mockWindowProvider: MockWindowProvider!
    var mockWindow: MockWindow!
    
    override func setUp() {
        super.setUp()
        mockWindowProvider = MockWindowProvider()
        mockWindow = MockWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 300),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        sut = WindowStateManager(windowProvider: mockWindowProvider)
    }
    
    override func tearDown() {
        sut = nil
        mockWindowProvider = nil
        mockWindow = nil
        super.tearDown()
    }
    
    // MARK: - 测试用例: isAnyWindowVisible
    
    /// 测试: 当没有窗口时，isAnyWindowVisible 应返回 false
    func test_isAnyWindowVisible_whenNoWindows_shouldReturnFalse() {
        // Given
        mockWindowProvider.mockWindows = []
        
        // When
        let result = sut.isAnyWindowVisible()
        
        // Then
        XCTAssertFalse(result, "当没有窗口时应返回 false")
    }
    
    /// 测试: 当有可见窗口时，isAnyWindowVisible 应返回 true
    func test_isAnyWindowVisible_whenHasVisibleWindow_shouldReturnTrue() {
        // Given
        mockWindow.mockIsVisible = true
        mockWindowProvider.mockWindows = [mockWindow]
        
        // When
        let result = sut.isAnyWindowVisible()
        
        // Then
        XCTAssertTrue(result, "当有可见窗口时应返回 true")
    }
    
    /// 测试: 当窗口隐藏时，isAnyWindowVisible 应返回 false
    func test_isAnyWindowVisible_whenWindowHidden_shouldReturnFalse() {
        // Given
        mockWindow.mockIsVisible = false
        mockWindowProvider.mockWindows = [mockWindow]
        
        // When
        let result = sut.isAnyWindowVisible()
        
        // Then
        XCTAssertFalse(result, "当窗口隐藏时应返回 false")
    }
    
    // MARK: - 测试用例: isAppInForeground
    
    /// 测试: 当应用是 key window 时，isAppInForeground 应返回 true
    func test_isAppInForeground_whenHasKeyWindow_shouldReturnTrue() {
        // Given
        mockWindow.mockIsKeyWindow = true
        mockWindowProvider.mockKeyWindow = mockWindow
        mockWindowProvider.mockIsActive = true
        
        // When
        let result = sut.isAppInForeground()
        
        // Then
        XCTAssertTrue(result, "当应用有 key window 时应返回 true")
    }
    
    /// 测试: 当应用不活跃时，isAppInForeground 应返回 false
    func test_isAppInForeground_whenNotActive_shouldReturnFalse() {
        // Given
        mockWindowProvider.mockIsActive = false
        mockWindowProvider.mockKeyWindow = nil
        
        // When
        let result = sut.isAppInForeground()
        
        // Then
        XCTAssertFalse(result, "当应用不活跃时应返回 false")
    }
    
    // MARK: - 测试用例: toggleMainWindow (核心功能)
    
    /// 测试: 当窗口隐藏时，toggle 应显示窗口
    func test_toggleMainWindow_whenHidden_shouldShowWindow() {
        // Given
        mockWindow.mockIsVisible = false
        mockWindowProvider.mockWindows = [mockWindow]
        mockWindowProvider.mockMainWindow = mockWindow
        
        // When
        sut.toggleMainWindow()
        
        // Then
        XCTAssertTrue(mockWindow.makeKeyAndOrderFrontCalled, "应调用 makeKeyAndOrderFront 显示窗口")
    }
    
    /// 测试: 当窗口可见且在前台时，toggle 应隐藏窗口
    func test_toggleMainWindow_whenVisibleAndFront_shouldHideWindow() {
        // Given
        mockWindow.mockIsVisible = true
        mockWindow.mockIsKeyWindow = true
        mockWindowProvider.mockWindows = [mockWindow]
        mockWindowProvider.mockMainWindow = mockWindow
        mockWindowProvider.mockKeyWindow = mockWindow
        mockWindowProvider.mockIsActive = true
        
        // When
        sut.toggleMainWindow()
        
        // Then
        XCTAssertFalse(mockWindowProvider.mockIsActive, "应隐藏应用")
    }
    
    /// 测试: 当窗口可见但不在前台时，toggle 应将窗口带到前台
    func test_toggleMainWindow_whenVisibleButNotFront_shouldBringToFront() {
        // Given
        mockWindow.mockIsVisible = true
        mockWindow.mockIsKeyWindow = false
        mockWindowProvider.mockWindows = [mockWindow]
        mockWindowProvider.mockMainWindow = mockWindow
        mockWindowProvider.mockKeyWindow = nil
        mockWindowProvider.mockIsActive = false
        
        // When
        sut.toggleMainWindow()
        
        // Then
        XCTAssertTrue(mockWindow.makeKeyAndOrderFrontCalled, "应调用 makeKeyAndOrderFront 将窗口带到前台")
    }
    
    /// 测试: 当没有主窗口时，toggle 不应崩溃
    func test_toggleMainWindow_whenNoMainWindow_shouldNotCrash() {
        // Given
        mockWindowProvider.mockWindows = []
        mockWindowProvider.mockMainWindow = nil
        
        // When / Then - 不应崩溃
        sut.toggleMainWindow()
    }
    
    // MARK: - 测试用例: showAllWindows
    
    /// 测试: showAllWindows 应显示所有窗口
    func test_showAllWindows_shouldMakeAllWindowsVisible() {
        // Given
        let mockWindow2 = MockWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 300),
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        mockWindow.mockIsVisible = false
        mockWindow2.mockIsVisible = false
        mockWindowProvider.mockWindows = [mockWindow, mockWindow2]
        
        // When
        sut.showAllWindows()
        
        // Then
        XCTAssertTrue(mockWindow.makeKeyAndOrderFrontCalled || mockWindow.orderFrontCalled, 
                      "应显示第一个窗口")
    }
    
    // MARK: - 测试用例: hideAllWindows
    
    /// 测试: hideAllWindows 应隐藏应用
    func test_hideAllWindows_shouldHideApp() {
        // Given
        mockWindow.mockIsVisible = true
        mockWindowProvider.mockWindows = [mockWindow]
        mockWindowProvider.mockIsActive = true
        
        // When
        sut.hideAllWindows()
        
        // Then
        XCTAssertFalse(mockWindowProvider.mockIsActive, "应隐藏应用")
    }
}

