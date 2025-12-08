//
//  SettingsManagerTests.swift
//  TTDockTests
//
//  Created by TTDock on 2025/12/08.
//  动效控制功能 - 阶段 1: 设置管理器测试 (TDD - Red Phase)
//

import XCTest
@testable import TTDock

// MARK: - 测试类

final class SettingsManagerTests: XCTestCase {
    
    var sut: SettingsManager!
    
    override func setUp() {
        super.setUp()
        // 使用测试专用的 UserDefaults
        let testDefaults = UserDefaults(suiteName: "TTDockTests")!
        testDefaults.removePersistentDomain(forName: "TTDockTests")
        sut = SettingsManager(userDefaults: testDefaults)
    }
    
    override func tearDown() {
        sut = nil
        super.tearDown()
    }
    
    // MARK: - 测试: 动效设置
    
    /// 测试: 默认应启用动效
    func test_animationEnabled_default_shouldBeTrue() {
        // When
        let enabled = sut.animationEnabled
        
        // Then
        XCTAssertTrue(enabled, "默认应启用动效")
    }
    
    /// 测试: 设置启用动效
    func test_animationEnabled_setTrue_shouldPersist() {
        // When
        sut.animationEnabled = true
        
        // Then
        XCTAssertTrue(sut.animationEnabled, "应该保存为 true")
    }
    
    /// 测试: 设置禁用动效
    func test_animationEnabled_setFalse_shouldPersist() {
        // When
        sut.animationEnabled = false
        
        // Then
        XCTAssertFalse(sut.animationEnabled, "应该保存为 false")
    }
    
    /// 测试: 设置应持久化
    func test_animationEnabled_shouldPersistAcrossInstances() {
        // Given
        let testDefaults = UserDefaults(suiteName: "TTDockTests")!
        let manager1 = SettingsManager(userDefaults: testDefaults)
        manager1.animationEnabled = false
        
        // When
        let manager2 = SettingsManager(userDefaults: testDefaults)
        
        // Then
        XCTAssertFalse(manager2.animationEnabled, "设置应在实例间持久化")
    }
    
    // MARK: - 测试: 动效时长
    
    /// 测试: 默认动效时长
    func test_animationDuration_default_shouldBeReasonable() {
        // When
        let duration = sut.animationDuration
        
        // Then
        XCTAssertGreaterThan(duration, 0, "动效时长应大于 0")
        XCTAssertLessThanOrEqual(duration, 1.0, "动效时长应不超过 1 秒")
    }
    
    /// 测试: 设置动效时长
    func test_animationDuration_set_shouldPersist() {
        // When
        sut.animationDuration = 0.5
        
        // Then
        XCTAssertEqual(sut.animationDuration, 0.5, accuracy: 0.01, "应该保存动效时长")
    }
    
    // MARK: - 测试: 重置设置
    
    /// 测试: 重置所有设置
    func test_resetToDefaults_shouldRestoreDefaultValues() {
        // Given
        sut.animationEnabled = false
        sut.animationDuration = 0.8
        
        // When
        sut.resetToDefaults()
        
        // Then
        XCTAssertTrue(sut.animationEnabled, "动效应恢复为启用")
        XCTAssertEqual(sut.animationDuration, SettingsManager.defaultAnimationDuration, 
                       accuracy: 0.01, "时长应恢复为默认值")
    }
    
    // MARK: - 测试: 单例
    
    /// 测试: 共享实例
    func test_shared_shouldReturnSameInstance() {
        // When
        let instance1 = SettingsManager.shared
        let instance2 = SettingsManager.shared
        
        // Then
        XCTAssertTrue(instance1 === instance2, "应返回同一实例")
    }
}

