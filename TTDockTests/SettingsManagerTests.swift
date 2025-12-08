//
//  SettingsManagerTests.swift
//  TTDockTests
//
//  Created by TTDock on 2025/12/08.
//  动效控制功能 - 设置管理器测试 (TDD)
//

import XCTest
@testable import TTDock

// MARK: - 测试类

final class SettingsManagerTests: XCTestCase {
    
    var sut: SettingsManager!
    
    override func setUp() {
        super.setUp()
        let testDefaults = UserDefaults(suiteName: "TTDockTests")!
        testDefaults.removePersistentDomain(forName: "TTDockTests")
        sut = SettingsManager(userDefaults: testDefaults)
    }
    
    override func tearDown() {
        sut = nil
        super.tearDown()
    }
    
    // MARK: - 测试: 动效开关
    
    func test_animationEnabled_default_shouldBeTrue() {
        let enabled = sut.animationEnabled
        XCTAssertTrue(enabled, "默认应启用动效")
    }
    
    func test_animationEnabled_setTrue_shouldPersist() {
        sut.animationEnabled = true
        XCTAssertTrue(sut.animationEnabled, "应该保存为 true")
    }
    
    func test_animationEnabled_setFalse_shouldPersist() {
        sut.animationEnabled = false
        XCTAssertFalse(sut.animationEnabled, "应该保存为 false")
    }
    
    func test_animationEnabled_shouldPersistAcrossInstances() {
        let testDefaults = UserDefaults(suiteName: "TTDockTests")!
        let manager1 = SettingsManager(userDefaults: testDefaults)
        manager1.animationEnabled = false
        
        let manager2 = SettingsManager(userDefaults: testDefaults)
        XCTAssertFalse(manager2.animationEnabled, "设置应在实例间持久化")
    }
    
    // MARK: - 测试: 动效时长
    
    func test_animationDuration_default_shouldBeReasonable() {
        let duration = sut.animationDuration
        XCTAssertGreaterThan(duration, 0, "动效时长应大于 0")
        XCTAssertLessThanOrEqual(duration, 1.0, "动效时长应不超过 1 秒")
    }
    
    func test_animationDuration_set_shouldPersist() {
        sut.animationDuration = 0.5
        XCTAssertEqual(sut.animationDuration, 0.5, accuracy: 0.01, "应该保存动效时长")
    }
    
    // MARK: - 测试: 动效类型
    
    func test_animationType_default_shouldBeFade() {
        let type = sut.animationType
        XCTAssertEqual(type, .fade, "默认应为淡入淡出")
    }
    
    func test_animationType_setNone_shouldPersist() {
        sut.animationType = .none
        XCTAssertEqual(sut.animationType, .none, "应保存为无动效")
    }
    
    func test_animationType_setScale_shouldPersist() {
        sut.animationType = .scale
        XCTAssertEqual(sut.animationType, .scale, "应保存为缩放效果")
    }
    
    func test_animationType_setGenie_shouldPersist() {
        sut.animationType = .genie
        XCTAssertEqual(sut.animationType, .genie, "应保存为精灵效果")
    }
    
    func test_animationType_setSlideDown_shouldPersist() {
        sut.animationType = .slideDown
        XCTAssertEqual(sut.animationType, .slideDown, "应保存为向下滑动")
    }
    
    func test_animationType_setSlideUp_shouldPersist() {
        sut.animationType = .slideUp
        XCTAssertEqual(sut.animationType, .slideUp, "应保存为向上滑动")
    }
    
    func test_animationType_allCases_shouldHaveNames() {
        for type in AnimationType.allCases {
            XCTAssertFalse(type.name.isEmpty, "\(type) 应有名称")
            XCTAssertFalse(type.description.isEmpty, "\(type) 应有描述")
        }
    }
    
    // MARK: - 测试: 动效速度
    
    func test_animationSpeed_default_shouldBeNormal() {
        let speed = sut.animationSpeed
        XCTAssertEqual(speed, .normal, "默认应为正常速度")
    }
    
    func test_animationSpeed_setFast_shouldPersist() {
        sut.animationSpeed = .fast
        XCTAssertEqual(sut.animationSpeed, .fast, "应保存为快速")
        XCTAssertEqual(sut.animationDuration, AnimationSpeed.fast.duration, accuracy: 0.01, "时长应更新")
    }
    
    func test_animationSpeed_setNormal_shouldPersist() {
        sut.animationSpeed = .normal
        XCTAssertEqual(sut.animationSpeed, .normal, "应保存为正常")
        XCTAssertEqual(sut.animationDuration, AnimationSpeed.normal.duration, accuracy: 0.01, "时长应更新")
    }
    
    func test_animationSpeed_setSlow_shouldPersist() {
        sut.animationSpeed = .slow
        XCTAssertEqual(sut.animationSpeed, .slow, "应保存为慢速")
        XCTAssertEqual(sut.animationDuration, AnimationSpeed.slow.duration, accuracy: 0.01, "时长应更新")
    }
    
    func test_animationSpeed_allCases_shouldHaveValidDurations() {
        for speed in AnimationSpeed.allCases {
            XCTAssertGreaterThan(speed.duration, 0, "\(speed) 时长应大于 0")
            XCTAssertLessThan(speed.duration, 1.0, "\(speed) 时长应小于 1 秒")
        }
    }
    
    // MARK: - 测试: 重置
    
    func test_resetToDefaults_shouldRestoreDefaultValues() {
        sut.animationEnabled = false
        sut.animationType = .scale
        sut.animationSpeed = .slow
        
        sut.resetToDefaults()
        
        XCTAssertTrue(sut.animationEnabled, "动效应恢复为启用")
        XCTAssertEqual(sut.animationType, .fade, "类型应恢复为淡入淡出")
        XCTAssertEqual(sut.animationSpeed, .normal, "速度应恢复为正常")
        XCTAssertEqual(sut.animationDuration, SettingsManager.defaultAnimationDuration, 
                       accuracy: 0.01, "时长应恢复为默认值")
    }
    
    // MARK: - 测试: 单例
    
    func test_shared_shouldReturnSameInstance() {
        let instance1 = SettingsManager.shared
        let instance2 = SettingsManager.shared
        XCTAssertTrue(instance1 === instance2, "应返回同一实例")
    }
}
