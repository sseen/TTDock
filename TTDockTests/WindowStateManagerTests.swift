//
//  WindowStateManagerTests.swift
//  TTDockTests
//
//  Created by TTDock on 2025/12/08.
//

import XCTest
@testable import TTDock

// MARK: - Mock 对象

class MockWindow: NSWindow {
    var mockIsVisible: Bool = false
    var mockIsKeyWindow: Bool = false
    var mockIsMainWindow: Bool = false
    
    var orderFrontCalled = false
    var orderOutCalled = false
    var makeKeyAndOrderFrontCalled = false
    
    override var isVisible: Bool { mockIsVisible }
    override var isKeyWindow: Bool { mockIsKeyWindow }
    override var isMainWindow: Bool { mockIsMainWindow }
    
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

class MockWindowProvider: WindowProviding {
    var mockWindows: [NSWindow] = []
    var mockMainWindow: NSWindow?
    var mockKeyWindow: NSWindow?
    var mockIsActive: Bool = true
    var mockIsHidden: Bool = false
    
    var hideCalled = false
    var unhideCalled = false
    var activateCalled = false
    
    var windows: [NSWindow] { mockWindows }
    var mainWindow: NSWindow? { mockMainWindow }
    var keyWindow: NSWindow? { mockKeyWindow }
    var isActive: Bool { mockIsActive }
    var isHidden: Bool { mockIsHidden }
    
    func activate(ignoringOtherApps flag: Bool) {
        activateCalled = true
        mockIsActive = true
        mockIsHidden = false
    }
    
    func hide(_ sender: Any?) {
        hideCalled = true
        mockIsActive = false
        mockIsHidden = true
    }
    
    func unhide(_ sender: Any?) {
        unhideCalled = true
        mockIsHidden = false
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
    
    // MARK: - 基础测试
    
    func test_toggleMainWindow_whenNoWindows_shouldNotCrash() {
        // Given
        mockWindowProvider.mockWindows = []
        
        // When / Then - 不应崩溃
        sut.toggleMainWindow()
    }
    
    func test_toggleMainWindow_whenWindowHidden_shouldShow() {
        // Given
        mockWindow.mockIsVisible = false
        mockWindowProvider.mockWindows = [mockWindow]
        mockWindowProvider.mockMainWindow = mockWindow
        mockWindowProvider.mockIsHidden = false
        mockWindowProvider.mockIsActive = true
        
        // When
        sut.toggleMainWindow()
        
        // Then
        XCTAssertTrue(mockWindow.makeKeyAndOrderFrontCalled, "应显示窗口")
    }
    
    func test_toggleMainWindow_whenVisibleAndFront_shouldHide() {
        // Given
        mockWindow.mockIsVisible = true
        mockWindow.mockIsKeyWindow = true
        mockWindowProvider.mockWindows = [mockWindow]
        mockWindowProvider.mockMainWindow = mockWindow
        mockWindowProvider.mockKeyWindow = mockWindow
        mockWindowProvider.mockIsActive = true
        mockWindowProvider.mockIsHidden = false
        
        // When
        sut.toggleMainWindow()
        
        // Then
        XCTAssertTrue(mockWindowProvider.hideCalled, "应隐藏应用")
    }
    
    func test_toggleMainWindow_whenVisibleButNotFront_shouldBringToFront() {
        // Given
        mockWindow.mockIsVisible = true
        mockWindow.mockIsKeyWindow = false
        mockWindowProvider.mockWindows = [mockWindow]
        mockWindowProvider.mockMainWindow = mockWindow
        mockWindowProvider.mockKeyWindow = nil
        mockWindowProvider.mockIsActive = false
        mockWindowProvider.mockIsHidden = false
        
        // When
        sut.toggleMainWindow()
        
        // Then
        XCTAssertTrue(mockWindow.makeKeyAndOrderFrontCalled, "应将窗口带到前台")
    }
    
    // MARK: - 核心场景：隐藏后再显示
    
    func test_toggleMainWindow_hideShowCycle() {
        // Given: 初始状态 - 窗口可见且在前台
        mockWindow.mockIsVisible = true
        mockWindow.mockIsKeyWindow = true
        mockWindowProvider.mockWindows = [mockWindow]
        mockWindowProvider.mockMainWindow = mockWindow
        mockWindowProvider.mockKeyWindow = mockWindow
        mockWindowProvider.mockIsActive = true
        mockWindowProvider.mockIsHidden = false
        
        // When: 第一次点击 - 隐藏
        sut.toggleMainWindow()
        
        // Then: 应该调用 hide
        XCTAssertTrue(mockWindowProvider.hideCalled, "第一次点击应隐藏")
        
        // 重置调用记录，模拟隐藏后的状态
        // 注意：macOS 在调用 applicationShouldHandleReopen 之前会自动 unhide
        // 所以 isHidden 会变成 false
        mockWindowProvider.hideCalled = false
        mockWindowProvider.unhideCalled = false
        mockWindow.makeKeyAndOrderFrontCalled = false
        mockWindowProvider.mockIsHidden = false  // macOS 自动 unhide 了
        mockWindowProvider.mockIsActive = false  // 但应用不在前台
        mockWindowProvider.mockKeyWindow = nil
        
        // When: 第二次点击 - 应该显示
        // 由于 wasHiddenByUser 标志，应该进入显示分支
        sut.toggleMainWindow()
        
        // Then: 应该显示窗口
        XCTAssertTrue(mockWindow.makeKeyAndOrderFrontCalled, "第二次点击应显示窗口")
        XCTAssertTrue(mockWindowProvider.activateCalled, "应激活应用")
    }
    
    func test_toggleMainWindow_multipleHideShowCycles() {
        // 测试多次隐藏/显示循环
        mockWindow.mockIsVisible = true
        mockWindow.mockIsKeyWindow = true
        mockWindowProvider.mockWindows = [mockWindow]
        mockWindowProvider.mockMainWindow = mockWindow
        mockWindowProvider.mockKeyWindow = mockWindow
        mockWindowProvider.mockIsActive = true
        mockWindowProvider.mockIsHidden = false
        
        // 第一次循环
        sut.toggleMainWindow() // 隐藏
        XCTAssertTrue(mockWindowProvider.hideCalled)
        
        // 模拟 macOS 自动 unhide
        mockWindowProvider.hideCalled = false
        mockWindowProvider.mockIsHidden = false
        mockWindowProvider.mockIsActive = false
        mockWindow.makeKeyAndOrderFrontCalled = false
        
        sut.toggleMainWindow() // 显示
        XCTAssertTrue(mockWindow.makeKeyAndOrderFrontCalled)
        
        // 重置为前台状态
        mockWindow.makeKeyAndOrderFrontCalled = false
        mockWindowProvider.mockIsActive = true
        mockWindowProvider.mockKeyWindow = mockWindow
        
        // 第二次循环
        sut.toggleMainWindow() // 隐藏
        XCTAssertTrue(mockWindowProvider.hideCalled)
        
        mockWindowProvider.hideCalled = false
        mockWindowProvider.mockIsHidden = false
        mockWindowProvider.mockIsActive = false
        mockWindow.makeKeyAndOrderFrontCalled = false
        
        sut.toggleMainWindow() // 显示
        XCTAssertTrue(mockWindow.makeKeyAndOrderFrontCalled)
    }
}
