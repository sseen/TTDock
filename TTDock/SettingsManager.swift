//
//  SettingsManager.swift
//  TTDock
//
//  Created by TTDock on 2025/12/08.
//  动效控制功能 - 设置管理器
//

import Foundation

// MARK: - 动效类型

/// 动效类型枚举
enum AnimationType: Int, CaseIterable {
    case none = 0           // 无动效
    case fade = 1           // 淡入淡出
    case scale = 2          // 缩放效果
    case genie = 3          // 精灵效果（需系统支持）
    case slideDown = 4      // 向下滑动
    case slideUp = 5        // 向上滑动
    
    var name: String {
        switch self {
        case .none: return "无动效"
        case .fade: return "淡入淡出"
        case .scale: return "缩放效果"
        case .genie: return "精灵效果 (系统)"
        case .slideDown: return "向下滑动"
        case .slideUp: return "向上滑动"
        }
    }
    
    var description: String {
        switch self {
        case .none: return "直接隐藏/显示，无任何动画"
        case .fade: return "窗口透明度渐变"
        case .scale: return "窗口缩放消失/出现"
        case .genie: return "使用系统的精灵效果（需在系统设置中启用）"
        case .slideDown: return "窗口向下滑出"
        case .slideUp: return "窗口向上滑出"
        }
    }
}

// MARK: - 动效速度

/// 动效速度预设
enum AnimationSpeed: Int, CaseIterable {
    case fast = 0       // 快速
    case normal = 1     // 正常
    case slow = 2       // 慢速
    
    var name: String {
        switch self {
        case .fast: return "快速"
        case .normal: return "正常"
        case .slow: return "慢速"
        }
    }
    
    var duration: TimeInterval {
        switch self {
        case .fast: return 0.15
        case .normal: return 0.25
        case .slow: return 0.4
        }
    }
}

// MARK: - 设置管理器

/// 管理用户设置的类
final class SettingsManager {
    
    // MARK: - 单例
    
    static let shared = SettingsManager()
    
    // MARK: - 常量
    
    static let defaultAnimationDuration: TimeInterval = 0.25
    
    private enum Keys {
        static let animationEnabled = "TTDock.animationEnabled"
        static let animationDuration = "TTDock.animationDuration"
        static let animationType = "TTDock.animationType"
        static let animationSpeed = "TTDock.animationSpeed"
    }
    
    // MARK: - 属性
    
    private let userDefaults: UserDefaults
    
    // MARK: - 初始化
    
    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        registerDefaults()
    }
    
    private func registerDefaults() {
        userDefaults.register(defaults: [
            Keys.animationEnabled: true,
            Keys.animationDuration: Self.defaultAnimationDuration,
            Keys.animationType: AnimationType.fade.rawValue,
            Keys.animationSpeed: AnimationSpeed.normal.rawValue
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
    
    /// 动效类型
    var animationType: AnimationType {
        get {
            let rawValue = userDefaults.integer(forKey: Keys.animationType)
            return AnimationType(rawValue: rawValue) ?? .fade
        }
        set {
            userDefaults.set(newValue.rawValue, forKey: Keys.animationType)
            print("📍 设置动效类型: \(newValue.name)")
        }
    }
    
    /// 动效速度
    var animationSpeed: AnimationSpeed {
        get {
            let rawValue = userDefaults.integer(forKey: Keys.animationSpeed)
            return AnimationSpeed(rawValue: rawValue) ?? .normal
        }
        set {
            userDefaults.set(newValue.rawValue, forKey: Keys.animationSpeed)
            animationDuration = newValue.duration
            print("📍 设置动效速度: \(newValue.name)")
        }
    }
    
    // MARK: - 重置
    
    func resetToDefaults() {
        animationEnabled = true
        animationType = .fade
        animationSpeed = .normal
        animationDuration = Self.defaultAnimationDuration
        print("📍 已重置所有设置")
    }
}
