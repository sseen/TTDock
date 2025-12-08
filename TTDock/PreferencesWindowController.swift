//
//  PreferencesWindowController.swift
//  TTDock
//
//  Created by TTDock on 2025/12/08.
//  动效控制功能 - 设置界面
//

import Cocoa

// MARK: - 设置窗口控制器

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
    
    // MARK: - UI 元素
    
    private var animationTypePopup: NSPopUpButton!
    private var speedSegment: NSSegmentedControl!
    private var previewButton: NSButton!
    
    // MARK: - 初始化
    
    convenience init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 450, height: 320),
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
        
        var y: CGFloat = 280
        
        // === 标题 ===
        let titleLabel = createLabel(text: "🎬 动效设置", fontSize: 18, bold: true)
        titleLabel.frame = NSRect(x: 20, y: y, width: 200, height: 24)
        contentView.addSubview(titleLabel)
        
        y -= 35
        
        // === 分隔线 ===
        let separator1 = NSBox()
        separator1.boxType = .separator
        separator1.frame = NSRect(x: 20, y: y, width: 410, height: 1)
        contentView.addSubview(separator1)
        
        y -= 30
        
        // === 启用动效 ===
        let animationCheckbox = NSButton(checkboxWithTitle: "启用窗口切换动效", target: self, action: #selector(animationToggled(_:)))
        animationCheckbox.frame = NSRect(x: 20, y: y, width: 200, height: 24)
        animationCheckbox.state = SettingsManager.shared.animationEnabled ? .on : .off
        animationCheckbox.tag = 100
        contentView.addSubview(animationCheckbox)
        
        y -= 35
        
        // === 动效类型 ===
        let typeLabel = createLabel(text: "动效类型:", fontSize: 13, bold: false)
        typeLabel.frame = NSRect(x: 20, y: y, width: 80, height: 20)
        contentView.addSubview(typeLabel)
        
        animationTypePopup = NSPopUpButton(frame: NSRect(x: 100, y: y - 2, width: 200, height: 26))
        for type in AnimationType.allCases {
            animationTypePopup.addItem(withTitle: type.name)
        }
        animationTypePopup.selectItem(at: SettingsManager.shared.animationType.rawValue)
        animationTypePopup.target = self
        animationTypePopup.action = #selector(animationTypeChanged(_:))
        contentView.addSubview(animationTypePopup)
        
        y -= 25
        
        // 动效说明
        let descLabel = createLabel(text: SettingsManager.shared.animationType.description, fontSize: 11, bold: false)
        descLabel.textColor = .secondaryLabelColor
        descLabel.frame = NSRect(x: 100, y: y, width: 320, height: 16)
        descLabel.tag = 101
        contentView.addSubview(descLabel)
        
        y -= 40
        
        // === 动效速度 ===
        let speedLabel = createLabel(text: "动效速度:", fontSize: 13, bold: false)
        speedLabel.frame = NSRect(x: 20, y: y, width: 80, height: 20)
        contentView.addSubview(speedLabel)
        
        speedSegment = NSSegmentedControl(labels: ["快速", "正常", "慢速"], trackingMode: .selectOne, target: self, action: #selector(speedChanged(_:)))
        speedSegment.frame = NSRect(x: 100, y: y - 2, width: 200, height: 24)
        speedSegment.selectedSegment = SettingsManager.shared.animationSpeed.rawValue
        contentView.addSubview(speedSegment)
        
        y -= 45
        
        // === 预览 ===
        let previewSeparator = NSBox()
        previewSeparator.boxType = .separator
        previewSeparator.frame = NSRect(x: 20, y: y, width: 410, height: 1)
        contentView.addSubview(previewSeparator)
        
        y -= 30
        
        let previewLabel = createLabel(text: "预览效果:", fontSize: 13, bold: false)
        previewLabel.frame = NSRect(x: 20, y: y, width: 80, height: 20)
        contentView.addSubview(previewLabel)
        
        previewButton = NSButton(title: "🎯 测试动效", target: self, action: #selector(previewAnimation(_:)))
        previewButton.bezelStyle = .rounded
        previewButton.frame = NSRect(x: 100, y: y - 3, width: 120, height: 26)
        contentView.addSubview(previewButton)
        
        let previewHint = createLabel(text: "点击测试当前动效（会隐藏再显示此窗口）", fontSize: 11, bold: false)
        previewHint.textColor = .secondaryLabelColor
        previewHint.frame = NSRect(x: 230, y: y, width: 200, height: 16)
        contentView.addSubview(previewHint)
        
        y -= 50
        
        // === 底部按钮 ===
        let resetButton = NSButton(title: "恢复默认", target: self, action: #selector(resetDefaults(_:)))
        resetButton.bezelStyle = .rounded
        resetButton.frame = NSRect(x: 20, y: 15, width: 90, height: 26)
        contentView.addSubview(resetButton)
        
        // 系统设置提示
        let systemHint = createLabel(text: "💡 提示: 精灵效果需在「系统设置 → 桌面与程序坞」中设置", fontSize: 11, bold: false)
        systemHint.textColor = .tertiaryLabelColor
        systemHint.frame = NSRect(x: 120, y: 18, width: 320, height: 16)
        contentView.addSubview(systemHint)
        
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
    }
    
    @objc private func animationTypeChanged(_ sender: NSPopUpButton) {
        guard let type = AnimationType(rawValue: sender.indexOfSelectedItem) else { return }
        SettingsManager.shared.animationType = type
        
        // 更新说明文字
        if let descLabel = window?.contentView?.viewWithTag(101) as? NSTextField {
            descLabel.stringValue = type.description
        }
    }
    
    @objc private func speedChanged(_ sender: NSSegmentedControl) {
        guard let speed = AnimationSpeed(rawValue: sender.selectedSegment) else { return }
        SettingsManager.shared.animationSpeed = speed
    }
    
    @objc private func previewAnimation(_ sender: NSButton) {
        guard let window = self.window else { return }
        
        let animator = WindowAnimator()
        let type = SettingsManager.shared.animationType
        let duration = SettingsManager.shared.animationDuration
        
        // 执行隐藏动画
        animator.animate(window: window, type: type, show: false, duration: duration) {
            // 短暂延迟后显示
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                animator.animate(window: window, type: type, show: true, duration: duration, completion: nil)
            }
        }
    }
    
    @objc private func resetDefaults(_ sender: NSButton) {
        SettingsManager.shared.resetToDefaults()
        
        // 更新 UI
        if let checkbox = window?.contentView?.viewWithTag(100) as? NSButton {
            checkbox.state = .on
        }
        animationTypePopup.selectItem(at: AnimationType.fade.rawValue)
        speedSegment.selectedSegment = AnimationSpeed.normal.rawValue
        
        if let descLabel = window?.contentView?.viewWithTag(101) as? NSTextField {
            descLabel.stringValue = AnimationType.fade.description
        }
    }
}

// MARK: - 窗口动画器

/// 窗口动画执行器
class WindowAnimator {
    
    /// 执行窗口动画
    func animate(window: NSWindow, type: AnimationType, show: Bool, duration: TimeInterval, completion: (() -> Void)?) {
        
        switch type {
        case .none:
            // 无动效
            if show {
                window.makeKeyAndOrderFront(nil)
            } else {
                window.orderOut(nil)
            }
            completion?()
            
        case .fade:
            // 淡入淡出
            animateFade(window: window, show: show, duration: duration, completion: completion)
            
        case .scale:
            // 缩放效果
            animateScale(window: window, show: show, duration: duration, completion: completion)
            
        case .genie:
            // 精灵效果（使用系统 miniaturize）
            if show {
                window.deminiaturize(nil)
            } else {
                window.miniaturize(nil)
            }
            completion?()
            
        case .slideDown:
            // 向下滑动
            animateSlide(window: window, show: show, direction: .down, duration: duration, completion: completion)
            
        case .slideUp:
            // 向上滑动
            animateSlide(window: window, show: show, direction: .up, duration: duration, completion: completion)
        }
    }
    
    // MARK: - 淡入淡出
    
    private func animateFade(window: NSWindow, show: Bool, duration: TimeInterval, completion: (() -> Void)?) {
        if show {
            window.alphaValue = 0
            window.makeKeyAndOrderFront(nil)
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = duration
                context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                window.animator().alphaValue = 1
            }, completionHandler: completion)
        } else {
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = duration
                context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                window.animator().alphaValue = 0
            }, completionHandler: {
                window.orderOut(nil)
                window.alphaValue = 1
                completion?()
            })
        }
    }
    
    // MARK: - 缩放效果
    
    private func animateScale(window: NSWindow, show: Bool, duration: TimeInterval, completion: (() -> Void)?) {
        let originalFrame = window.frame
        
        if show {
            // 从中心缩放显示
            let centerX = originalFrame.midX
            let centerY = originalFrame.midY
            let smallFrame = NSRect(
                x: centerX - 10,
                y: centerY - 10,
                width: 20,
                height: 20
            )
            
            window.setFrame(smallFrame, display: false)
            window.alphaValue = 0
            window.makeKeyAndOrderFront(nil)
            
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = duration
                context.timingFunction = CAMediaTimingFunction(name: .easeOut)
                window.animator().setFrame(originalFrame, display: true)
                window.animator().alphaValue = 1
            }, completionHandler: completion)
        } else {
            // 缩放到中心消失
            let centerX = originalFrame.midX
            let centerY = originalFrame.midY
            let smallFrame = NSRect(
                x: centerX - 10,
                y: centerY - 10,
                width: 20,
                height: 20
            )
            
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = duration
                context.timingFunction = CAMediaTimingFunction(name: .easeIn)
                window.animator().setFrame(smallFrame, display: true)
                window.animator().alphaValue = 0
            }, completionHandler: {
                window.orderOut(nil)
                window.setFrame(originalFrame, display: false)
                window.alphaValue = 1
                completion?()
            })
        }
    }
    
    // MARK: - 滑动效果
    
    enum SlideDirection {
        case up, down
    }
    
    private func animateSlide(window: NSWindow, show: Bool, direction: SlideDirection, duration: TimeInterval, completion: (() -> Void)?) {
        let originalFrame = window.frame
        let screenHeight = NSScreen.main?.frame.height ?? 1000
        
        let offscreenFrame: NSRect
        switch direction {
        case .down:
            offscreenFrame = NSRect(
                x: originalFrame.origin.x,
                y: -originalFrame.height,
                width: originalFrame.width,
                height: originalFrame.height
            )
        case .up:
            offscreenFrame = NSRect(
                x: originalFrame.origin.x,
                y: screenHeight + 50,
                width: originalFrame.width,
                height: originalFrame.height
            )
        }
        
        if show {
            window.setFrame(offscreenFrame, display: false)
            window.alphaValue = 1
            window.makeKeyAndOrderFront(nil)
            
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = duration
                context.timingFunction = CAMediaTimingFunction(name: .easeOut)
                window.animator().setFrame(originalFrame, display: true)
            }, completionHandler: completion)
        } else {
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = duration
                context.timingFunction = CAMediaTimingFunction(name: .easeIn)
                window.animator().setFrame(offscreenFrame, display: true)
            }, completionHandler: {
                window.orderOut(nil)
                window.setFrame(originalFrame, display: false)
                completion?()
            })
        }
    }
}
