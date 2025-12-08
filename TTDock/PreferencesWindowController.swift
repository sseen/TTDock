//
//  PreferencesWindowController.swift
//  TTDock
//
//  Created by TTDock on 2025/12/08.
//  动效控制功能 - 阶段 2: 设置界面
//
//  功能: 提供用户界面来控制动效设置
//

import Cocoa

// MARK: - 设置窗口控制器

/// 设置窗口控制器
final class PreferencesWindowController: NSWindowController {
    
    // MARK: - 单例
    
    private static var sharedInstance: PreferencesWindowController?
    
    static func showPreferences() {
        if sharedInstance == nil {
            sharedInstance = PreferencesWindowController()
        }
        sharedInstance?.showWindow(nil)
        sharedInstance?.window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    
    // MARK: - 初始化
    
    convenience init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 200),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "TTDock 设置"
        window.center()
        
        self.init(window: window)
        
        setupUI()
    }
    
    // MARK: - UI 设置
    
    private func setupUI() {
        guard let window = window else { return }
        
        let contentView = NSView(frame: window.contentView!.bounds)
        contentView.autoresizingMask = [.width, .height]
        
        // 标题
        let titleLabel = createLabel(text: "动效设置", fontSize: 16, bold: true)
        titleLabel.frame = NSRect(x: 20, y: 150, width: 360, height: 24)
        contentView.addSubview(titleLabel)
        
        // 分隔线
        let separator = NSBox()
        separator.boxType = .separator
        separator.frame = NSRect(x: 20, y: 140, width: 360, height: 1)
        contentView.addSubview(separator)
        
        // 动效开关
        let animationCheckbox = NSButton(checkboxWithTitle: "启用窗口切换动效", target: self, action: #selector(animationToggled(_:)))
        animationCheckbox.frame = NSRect(x: 20, y: 100, width: 200, height: 24)
        animationCheckbox.state = SettingsManager.shared.animationEnabled ? .on : .off
        animationCheckbox.tag = 1
        contentView.addSubview(animationCheckbox)
        
        // 动效说明
        let descLabel = createLabel(text: "关闭后，应用将直接隐藏/显示，无淡入淡出效果", fontSize: 11, bold: false)
        descLabel.textColor = .secondaryLabelColor
        descLabel.frame = NSRect(x: 40, y: 75, width: 340, height: 20)
        contentView.addSubview(descLabel)
        
        // 动效速度
        let speedLabel = createLabel(text: "动效速度:", fontSize: 13, bold: false)
        speedLabel.frame = NSRect(x: 20, y: 40, width: 80, height: 20)
        contentView.addSubview(speedLabel)
        
        let speedSlider = NSSlider(value: SettingsManager.shared.animationDuration, minValue: 0.1, maxValue: 0.5, target: self, action: #selector(speedChanged(_:)))
        speedSlider.frame = NSRect(x: 100, y: 40, width: 180, height: 20)
        speedSlider.tag = 2
        contentView.addSubview(speedSlider)
        
        let speedValueLabel = createLabel(text: String(format: "%.2fs", SettingsManager.shared.animationDuration), fontSize: 12, bold: false)
        speedValueLabel.frame = NSRect(x: 290, y: 40, width: 50, height: 20)
        speedValueLabel.tag = 3
        contentView.addSubview(speedValueLabel)
        
        // 重置按钮
        let resetButton = NSButton(title: "恢复默认", target: self, action: #selector(resetDefaults(_:)))
        resetButton.bezelStyle = .rounded
        resetButton.frame = NSRect(x: 290, y: 10, width: 90, height: 24)
        contentView.addSubview(resetButton)
        
        window.contentView = contentView
    }
    
    private func createLabel(text: String, fontSize: CGFloat, bold: Bool) -> NSTextField {
        let label = NSTextField(labelWithString: text)
        label.font = bold ? NSFont.boldSystemFont(ofSize: fontSize) : NSFont.systemFont(ofSize: fontSize)
        label.isEditable = false
        label.isBordered = false
        label.backgroundColor = .clear
        return label
    }
    
    // MARK: - 操作
    
    @objc private func animationToggled(_ sender: NSButton) {
        let enabled = sender.state == .on
        SettingsManager.shared.animationEnabled = enabled
        print("📍 动效设置: \(enabled ? "启用" : "禁用")")
    }
    
    @objc private func speedChanged(_ sender: NSSlider) {
        let duration = sender.doubleValue
        SettingsManager.shared.animationDuration = duration
        
        // 更新显示
        if let label = window?.contentView?.viewWithTag(3) as? NSTextField {
            label.stringValue = String(format: "%.2fs", duration)
        }
    }
    
    @objc private func resetDefaults(_ sender: NSButton) {
        SettingsManager.shared.resetToDefaults()
        
        // 更新 UI
        if let checkbox = window?.contentView?.viewWithTag(1) as? NSButton {
            checkbox.state = .on
        }
        if let slider = window?.contentView?.viewWithTag(2) as? NSSlider {
            slider.doubleValue = SettingsManager.defaultAnimationDuration
        }
        if let label = window?.contentView?.viewWithTag(3) as? NSTextField {
            label.stringValue = String(format: "%.2fs", SettingsManager.defaultAnimationDuration)
        }
    }
}

