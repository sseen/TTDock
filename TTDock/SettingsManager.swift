//
//  SettingsManager.swift
//  TTDock
//
//  Created by TTDock on 2025/12/08.
//  动效控制功能 - 阶段 1: 设置管理器
//
//  功能: 管理 TTDock 的用户设置，包括动效控制
//

import Foundation

// MARK: - 设置管理器

/// 管理用户设置的类
final class SettingsManager {
    
    // MARK: - 单例
    
    static let shared = SettingsManager()
    
    // MARK: - 常量
    
    /// 默认动效时长（秒）
    static let defaultAnimationDuration: TimeInterval = 0.25
    
    /// UserDefaults 键
    private enum Keys {
        static let animationEnabled = "TTDock.animationEnabled"
        static let animationDuration = "TTDock.animationDuration"
    }
    
    // MARK: - 属性
    
    private let userDefaults: UserDefaults
    
    // MARK: - 初始化
    
    /// 初始化设置管理器
    /// - Parameter userDefaults: UserDefaults 实例，默认为 standard
    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        registerDefaults()
    }
    
    /// 注册默认值
    private func registerDefaults() {
        userDefaults.register(defaults: [
            Keys.animationEnabled: true,
            Keys.animationDuration: Self.defaultAnimationDuration
        ])
    }
    
    // MARK: - 动效设置
    
    /// 是否启用动效
    var animationEnabled: Bool {
        get { userDefaults.bool(forKey: Keys.animationEnabled) }
        set { 
            userDefaults.set(newValue, forKey: Keys.animationEnabled)
            print("📍 设置动效: \(newValue ? "启用" : "禁用")")
        }
    }
    
    /// 动效时长（秒）
    var animationDuration: TimeInterval {
        get { 
            let value = userDefaults.double(forKey: Keys.animationDuration)
            return value > 0 ? value : Self.defaultAnimationDuration
        }
        set { 
            userDefaults.set(newValue, forKey: Keys.animationDuration)
            print("📍 设置动效时长: \(newValue)s")
        }
    }
    
    // MARK: - 重置
    
    /// 重置所有设置为默认值
    func resetToDefaults() {
        animationEnabled = true
        animationDuration = Self.defaultAnimationDuration
        print("📍 已重置所有设置")
    }
}

