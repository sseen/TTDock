//
//  PermissionsGuideWindowController.swift
//  TTDock
//
//  Created by TTDock on 2026/01/06.
//
//  权限引导 Sheet（辅助功能 + 输入监控）
//

import ApplicationServices
import Cocoa

final class PermissionsGuideWindowController: NSWindowController {
    private let dockMonitor: DockClickMonitor

    private let accessibilityStatusLabel = NSTextField(labelWithString: "")
    private let inputMonitoringStatusLabel = NSTextField(labelWithString: "")
    private let hintLabel = NSTextField(wrappingLabelWithString: "")

    init(dockMonitor: DockClickMonitor) {
        self.dockMonitor = dockMonitor

        let contentRect = NSRect(x: 0, y: 0, width: 520, height: 260)
        let window = NSWindow(
            contentRect: contentRect,
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        window.title = "权限设置"
        window.isReleasedWhenClosed = false

        super.init(window: window)
        setupUI()
        refreshStatus()
    }

    required init?(coder _: NSCoder) {
        return nil
    }

    func presentAsSheet(on parentWindow: NSWindow) {
        guard let window else { return }
        parentWindow.beginSheet(window, completionHandler: nil)
    }

    func dismissSheet() {
        guard let sheet = window, let parent = sheet.sheetParent else { return }
        parent.endSheet(sheet)
    }

    private func setupUI() {
        guard let contentView = window?.contentView else { return }

        let root = NSStackView()
        root.translatesAutoresizingMaskIntoConstraints = false
        root.orientation = .vertical
        root.spacing = 12
        root.alignment = .leading
        contentView.addSubview(root)

        NSLayoutConstraint.activate([
            root.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 16),
            root.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            root.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            root.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor, constant: -16),
        ])

        let titleLabel = NSTextField(labelWithString: "需要权限以启用「点击 Dock 图标隐藏/显示」")
        titleLabel.font = NSFont.systemFont(ofSize: 15, weight: .semibold)
        root.addArrangedSubview(titleLabel)

        let descLabel = NSTextField(wrappingLabelWithString: "TTDock 需要读取 Dock 区域信息并监听全局点击事件。请在系统设置中开启以下权限：")
        descLabel.textColor = .secondaryLabelColor
        descLabel.maximumNumberOfLines = 2
        root.addArrangedSubview(descLabel)

        root.addArrangedSubview(makePermissionRow(
            title: "辅助功能",
            statusLabel: accessibilityStatusLabel,
            buttonTitle: "打开设置",
            action: #selector(openAccessibilitySettings)
        ))

        root.addArrangedSubview(makePermissionRow(
            title: "输入监控",
            statusLabel: inputMonitoringStatusLabel,
            buttonTitle: "打开设置",
            action: #selector(openInputMonitoringSettings)
        ))

        hintLabel.stringValue = "开启后建议点击「重新检测」，或直接重启 TTDock。"
        hintLabel.textColor = .tertiaryLabelColor
        hintLabel.font = NSFont.systemFont(ofSize: 11)
        hintLabel.maximumNumberOfLines = 2
        root.addArrangedSubview(hintLabel)

        let buttonRow = NSStackView()
        buttonRow.orientation = .horizontal
        buttonRow.spacing = 8
        buttonRow.alignment = .centerY

        let spacer = NSView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        buttonRow.addArrangedSubview(spacer)

        let refreshButton = NSButton(title: "重新检测", target: self, action: #selector(refreshAndMaybeClose))
        refreshButton.bezelStyle = .rounded
        buttonRow.addArrangedSubview(refreshButton)

        let laterButton = NSButton(title: "稍后", target: self, action: #selector(closeSheet))
        laterButton.bezelStyle = .rounded
        buttonRow.addArrangedSubview(laterButton)

        root.addArrangedSubview(buttonRow)
    }

    private func makePermissionRow(
        title: String,
        statusLabel: NSTextField,
        buttonTitle: String,
        action: Selector
    ) -> NSView {
        let row = NSStackView()
        row.orientation = .horizontal
        row.spacing = 10
        row.alignment = .centerY

        let titleLabel = NSTextField(labelWithString: title)
        titleLabel.font = NSFont.systemFont(ofSize: 13, weight: .medium)
        titleLabel.widthAnchor.constraint(equalToConstant: 90).isActive = true

        statusLabel.font = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .regular)
        statusLabel.textColor = .secondaryLabelColor

        let button = NSButton(title: buttonTitle, target: self, action: action)
        button.bezelStyle = .rounded

        let spacer = NSView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)

        row.addArrangedSubview(titleLabel)
        row.addArrangedSubview(statusLabel)
        row.addArrangedSubview(spacer)
        row.addArrangedSubview(button)

        return row
    }

    private func refreshStatus() {
        let ax = dockMonitor.hasAccessibilityPermission()
        let input = dockMonitor.hasInputMonitoringPermission()

        accessibilityStatusLabel.stringValue = ax ? "✅ 已开启" : "❌ 未开启"
        inputMonitoringStatusLabel.stringValue = input ? "✅ 已开启" : "❌ 未开启"

        if ax, input {
            hintLabel.stringValue = "权限已开启：如果仍无效，请重启 TTDock（或稍等片刻让监听自动启动）。"
        } else {
            hintLabel.stringValue = "开启后建议点击「重新检测」，或直接重启 TTDock。"
        }
    }

    @objc private func refreshAndMaybeClose() {
        refreshStatus()
        if dockMonitor.hasRequiredPermissions() {
            closeSheet()
        }
    }

    @objc private func closeSheet() {
        dismissSheet()
    }

    @objc private func openAccessibilitySettings() {
        // 先请求权限，确保应用被添加到列表中
        dockMonitor.requestAccessibilityPermission()
        // 延迟打开设置，让系统有时间添加应用到列表
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            self.openSystemSettings(urlString: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")
        }
    }

    @objc private func openInputMonitoringSettings() {
        // 先请求权限，确保应用被添加到列表中
        dockMonitor.requestInputMonitoringPermission()
        // 延迟打开设置，让系统有时间添加应用到列表
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            self.openSystemSettings(urlString: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent")
        }
    }

    private func openSystemSettings(urlString: String) {
        guard let url = URL(string: urlString) else { return }
        NSWorkspace.shared.open(url)
    }
}
