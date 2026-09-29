//
//  ViewController.swift
//  TTDock
//
//  Created by x0s1n on 2025/12/08.
//  主窗口 - 隐藏统计（重力球 + 应用排行）
//

import Cocoa

class ViewController: NSViewController {
    // MARK: - UI 组件

    private var dateCaptionLabel: NSTextField!
    private var totalLabel: NSTextField!
    private var prevButton: NSButton!
    private var nextButton: NSButton!
    private var dateButton: NSButton!
    private var gravityBallView: GravityBallView!
    private var listStackView: NSStackView!
    private var listScrollView: NSScrollView!
    private var datePopover: NSPopover?

    // 状态
    private var selectedDate: Date = .init()

    private static let sideMargin: CGFloat = 20

    // MARK: - Lifecycle

    override func loadView() {
        view = NSView()
        view.wantsLayer = true
        view.frame = NSRect(x: 0, y: 0, width: 500, height: 640)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }

    override func viewWillAppear() {
        super.viewWillAppear()
        configureWindowChrome()
        refreshStatistics()
    }

    override func viewDidAppear() {
        super.viewDidAppear()
        gravityBallView?.startSimulation()
    }

    override func viewDidDisappear() {
        super.viewDidDisappear()
        gravityBallView?.stopSimulation()
        datePopover?.close()
    }

    /// 透明标题栏 + 内容延伸到标题栏下方，整个背景可拖动窗口
    private func configureWindowChrome() {
        guard let window = view.window else { return }
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.styleMask.insert(.fullSizeContentView)
        window.isMovableByWindowBackground = true
    }

    // MARK: - Setup UI

    private func setupUI() {
        let margin = Self.sideMargin

        // 窗口最小尺寸
        view.widthAnchor.constraint(greaterThanOrEqualToConstant: 440).isActive = true
        view.heightAnchor.constraint(greaterThanOrEqualToConstant: 560).isActive = true

        // --- 顶部：日期 + 大数字 ---
        dateCaptionLabel = NSTextField(labelWithString: "")
        dateCaptionLabel.font = NSFont.systemFont(ofSize: 13, weight: .medium)
        dateCaptionLabel.textColor = .secondaryLabelColor

        totalLabel = NSTextField(labelWithString: "0")
        totalLabel.font = Self.roundedFont(size: 48, weight: .bold)
        totalLabel.textColor = .labelColor

        let unitLabel = NSTextField(labelWithString: "次隐藏")
        unitLabel.font = NSFont.systemFont(ofSize: 15, weight: .medium)
        unitLabel.textColor = .secondaryLabelColor

        let totalRow = NSStackView(views: [totalLabel, unitLabel])
        totalRow.orientation = .horizontal
        totalRow.alignment = .lastBaseline
        totalRow.spacing = 6

        let titleStack = NSStackView(views: [dateCaptionLabel, totalRow])
        titleStack.translatesAutoresizingMaskIntoConstraints = false
        titleStack.orientation = .vertical
        titleStack.alignment = .leading
        titleStack.spacing = 0
        view.addSubview(titleStack)

        // --- 顶部右侧：日期导航 ---
        prevButton = makeSymbolButton("chevron.left", tooltip: "前一天", action: #selector(previousDay))
        nextButton = makeSymbolButton("chevron.right", tooltip: "后一天", action: #selector(nextDay))
        let infoButton = makeSymbolButton("info.circle", tooltip: "关于 TTDock", action: #selector(showAbout(_:)))

        dateButton = NSButton(title: "", target: self, action: #selector(showDatePicker(_:)))
        dateButton.image = NSImage(systemSymbolName: "calendar", accessibilityDescription: "选择日期")
        dateButton.imagePosition = .imageLeading
        dateButton.bezelStyle = .rounded
        dateButton.controlSize = .regular

        let navStack = NSStackView(views: [prevButton, dateButton, nextButton, infoButton])
        navStack.translatesAutoresizingMaskIntoConstraints = false
        navStack.orientation = .horizontal
        navStack.alignment = .centerY
        navStack.spacing = 4
        navStack.setCustomSpacing(14, after: nextButton)
        view.addSubview(navStack)

        // --- 重力球卡片 ---
        let card = CardView()
        card.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(card)

        gravityBallView = GravityBallView()
        gravityBallView.translatesAutoresizingMaskIntoConstraints = false
        gravityBallView.layer?.masksToBounds = false // 由卡片统一裁剪，避免球体边缘被切平
        card.addSubview(gravityBallView)

        // --- 排行标题行 ---
        let rankTitle = NSTextField(labelWithString: "应用排行")
        rankTitle.font = NSFont.systemFont(ofSize: 13, weight: .semibold)
        rankTitle.textColor = .secondaryLabelColor

        let clearButton = NSButton(title: "清除全部", target: self, action: #selector(clearAllData(_:)))
        clearButton.isBordered = false
        clearButton.font = NSFont.systemFont(ofSize: 12)
        clearButton.contentTintColor = .tertiaryLabelColor
        clearButton.toolTip = "清除全部统计数据"

        let rankSpacer = NSView()
        let rankRow = NSStackView(views: [rankTitle, rankSpacer, clearButton])
        rankRow.translatesAutoresizingMaskIntoConstraints = false
        rankRow.orientation = .horizontal
        rankRow.alignment = .centerY
        view.addSubview(rankRow)

        // --- 列表 ---
        listScrollView = NSScrollView()
        listScrollView.translatesAutoresizingMaskIntoConstraints = false
        listScrollView.hasVerticalScroller = true
        listScrollView.autohidesScrollers = true
        listScrollView.scrollerStyle = .overlay
        listScrollView.borderType = .noBorder
        listScrollView.drawsBackground = false

        listStackView = NSStackView()
        listStackView.translatesAutoresizingMaskIntoConstraints = false
        listStackView.orientation = .vertical
        listStackView.spacing = 8
        listStackView.alignment = .leading

        let documentView = FlippedView()
        documentView.translatesAutoresizingMaskIntoConstraints = false
        documentView.addSubview(listStackView)
        listScrollView.documentView = documentView
        view.addSubview(listScrollView)

        let clip = listScrollView.contentView
        let safe = view.safeAreaLayoutGuide

        NSLayoutConstraint.activate([
            titleStack.topAnchor.constraint(equalTo: safe.topAnchor, constant: 8),
            titleStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: margin),

            navStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -margin),
            navStack.centerYAnchor.constraint(equalTo: titleStack.centerYAnchor),
            navStack.leadingAnchor.constraint(greaterThanOrEqualTo: titleStack.trailingAnchor, constant: 12),

            card.topAnchor.constraint(equalTo: titleStack.bottomAnchor, constant: 16),
            card.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: margin),
            card.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -margin),
            card.heightAnchor.constraint(equalToConstant: 230),

            // 内缩 6pt，避免球体被卡片圆角裁切
            gravityBallView.topAnchor.constraint(equalTo: card.topAnchor, constant: 6),
            gravityBallView.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 6),
            gravityBallView.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -6),
            gravityBallView.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -6),

            rankRow.topAnchor.constraint(equalTo: card.bottomAnchor, constant: 22),
            rankRow.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: margin + 2),
            rankRow.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -margin),

            listScrollView.topAnchor.constraint(equalTo: rankRow.bottomAnchor, constant: 8),
            listScrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: margin),
            listScrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -margin),
            listScrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -margin),

            // 文档视图：宽度跟随 clipView，高度由 stackView 撑开
            documentView.topAnchor.constraint(equalTo: clip.topAnchor),
            documentView.leadingAnchor.constraint(equalTo: clip.leadingAnchor),
            documentView.widthAnchor.constraint(equalTo: clip.widthAnchor),

            listStackView.topAnchor.constraint(equalTo: documentView.topAnchor),
            listStackView.leadingAnchor.constraint(equalTo: documentView.leadingAnchor),
            listStackView.trailingAnchor.constraint(equalTo: documentView.trailingAnchor),
            listStackView.bottomAnchor.constraint(equalTo: documentView.bottomAnchor),
        ])
    }

    // MARK: - UI 工厂

    private static func roundedFont(size: CGFloat, weight: NSFont.Weight) -> NSFont {
        let base = NSFont.systemFont(ofSize: size, weight: weight)
        if let descriptor = base.fontDescriptor.withDesign(.rounded),
           let font = NSFont(descriptor: descriptor, size: size)
        {
            return font
        }
        return base
    }

    private func makeSymbolButton(_ symbol: String, tooltip: String, action: Selector) -> NSButton {
        let image = NSImage(systemSymbolName: symbol, accessibilityDescription: tooltip) ?? NSImage()
        let button = NSButton(image: image, target: self, action: action)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.isBordered = false
        button.focusRingType = .none
        button.imageScaling = .scaleProportionallyDown
        button.symbolConfiguration = NSImage.SymbolConfiguration(pointSize: 14, weight: .semibold)
        button.contentTintColor = .secondaryLabelColor
        button.toolTip = tooltip
        button.widthAnchor.constraint(equalToConstant: 28).isActive = true
        button.heightAnchor.constraint(equalToConstant: 28).isActive = true
        return button
    }

    // MARK: - 关于（弹层）

    @objc private func showAbout(_ sender: NSButton) {
        let content = NSViewController()
        content.view = createAboutView()

        let popover = NSPopover()
        popover.behavior = .transient
        popover.contentViewController = content
        popover.show(relativeTo: sender.bounds, of: sender, preferredEdge: .maxY)
    }

    private func createAboutView() -> NSView {
        let container = NSView(frame: NSRect(x: 0, y: 0, width: 300, height: 320))

        let stack = NSStackView()
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.orientation = .vertical
        stack.spacing = 10
        stack.alignment = .centerX
        container.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            stack.widthAnchor.constraint(equalToConstant: 260),
        ])

        let iconView = NSImageView()
        iconView.image = NSApp.applicationIconImage
        iconView.imageScaling = .scaleProportionallyUpOrDown
        iconView.widthAnchor.constraint(equalToConstant: 72).isActive = true
        iconView.heightAnchor.constraint(equalToConstant: 72).isActive = true
        stack.addArrangedSubview(iconView)

        let appName = NSTextField(labelWithString: "TTDock")
        appName.font = NSFont.systemFont(ofSize: 22, weight: .bold)
        stack.addArrangedSubview(appName)

        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        let versionLabel = NSTextField(labelWithString: "版本 \(version) (\(build))")
        versionLabel.font = NSFont.systemFont(ofSize: 12)
        versionLabel.textColor = .secondaryLabelColor
        stack.addArrangedSubview(versionLabel)
        stack.setCustomSpacing(16, after: versionLabel)

        let description = """
        为 macOS Dock 提供 Windows 11 风格的点击切换功能。

        • 点击 Dock 图标隐藏 / 显示应用窗口
        • 支持自定义动效和速度
        • 统计每日隐藏次数
        """
        let descLabel = NSTextField(wrappingLabelWithString: description)
        descLabel.font = NSFont.systemFont(ofSize: 12)
        descLabel.textColor = .labelColor
        descLabel.alignment = .left
        descLabel.preferredMaxLayoutWidth = 260
        stack.addArrangedSubview(descLabel)
        stack.setCustomSpacing(16, after: descLabel)

        let copyright = NSTextField(labelWithString: "© 2025 TTDock. All rights reserved.")
        copyright.font = NSFont.systemFont(ofSize: 11)
        copyright.textColor = .tertiaryLabelColor
        stack.addArrangedSubview(copyright)

        return container
    }

    // MARK: - 日期选择

    @objc private func showDatePicker(_ sender: NSButton) {
        if let popover = datePopover, popover.isShown {
            popover.close()
            return
        }

        let picker = NSDatePicker()
        picker.datePickerStyle = .clockAndCalendar
        picker.datePickerElements = .yearMonthDay
        picker.datePickerMode = .single
        picker.maxDate = Date()
        picker.dateValue = selectedDate
        picker.target = self
        picker.action = #selector(pickerChanged(_:))

        let todayButton = NSButton(title: "回到今天", target: self, action: #selector(goToToday))
        todayButton.bezelStyle = .rounded

        let stack = NSStackView(views: [picker, todayButton])
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 8
        stack.edgeInsets = NSEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
        stack.layoutSubtreeIfNeeded()
        stack.frame = NSRect(origin: .zero, size: stack.fittingSize)

        let content = NSViewController()
        content.view = stack

        let popover = NSPopover()
        popover.behavior = .transient
        popover.contentViewController = content
        popover.show(relativeTo: sender.bounds, of: sender, preferredEdge: .maxY)
        datePopover = popover
    }

    @objc private func pickerChanged(_ sender: NSDatePicker) {
        updateDate(sender.dateValue)
        datePopover?.close()
    }

    // MARK: - Actions

    @objc private func previousDay() {
        if let newDate = Calendar.current.date(byAdding: .day, value: -1, to: selectedDate) {
            updateDate(newDate)
        }
    }

    @objc private func nextDay() {
        if let newDate = Calendar.current.date(byAdding: .day, value: 1, to: selectedDate),
           newDate <= Date()
        {
            updateDate(newDate)
        }
    }

    @objc private func goToToday() {
        updateDate(Date())
        datePopover?.close()
    }

    private func updateDate(_ date: Date) {
        selectedDate = date
        refreshStatistics()
    }

    @objc private func clearAllData(_: Any?) {
        let alert = NSAlert()
        alert.messageText = "确定清除全部统计数据？"
        alert.informativeText = "此操作不可撤销。"
        alert.alertStyle = .warning
        alert.addButton(withTitle: "清除")
        alert.addButton(withTitle: "取消")

        if alert.runModal() == .alertFirstButtonReturn {
            HideStatisticsManager.shared.clearAllRecords()
            refreshStatistics()
        }
    }

    // MARK: - Data Refresh

    private func refreshStatistics() {
        guard gravityBallView != nil else { return }

        let stats = HideStatisticsManager.shared.getStatsForDate(selectedDate)
        let calendar = Calendar.current
        let isToday = calendar.isDateInToday(selectedDate)

        // 1. 顶部：日期 + 总数
        let total = stats.reduce(0) { $0 + $1.count }
        totalLabel.stringValue = "\(total)"

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日 EEEE"
        let dateText = formatter.string(from: selectedDate)
        dateCaptionLabel.stringValue = isToday ? "今天 · \(dateText)" : dateText

        formatter.dateFormat = "M月d日"
        dateButton.title = isToday ? "今天" : formatter.string(from: selectedDate)
        nextButton.isEnabled = !isToday
        nextButton.contentTintColor = isToday ? .quaternaryLabelColor : .secondaryLabelColor

        // 2. 重力球
        gravityBallView.data = stats

        // 3. 列表
        listStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }

        guard !stats.isEmpty else {
            let empty = makeEmptyState()
            listStackView.addArrangedSubview(empty)
            empty.widthAnchor.constraint(equalTo: listStackView.widthAnchor).isActive = true
            return
        }

        let maxCount = stats.first?.count ?? 1
        for stat in stats {
            let item = StatsListItemView()
            item.translatesAutoresizingMaskIntoConstraints = false
            item.stat = stat
            item.maxCount = maxCount
            listStackView.addArrangedSubview(item)
            item.widthAnchor.constraint(equalTo: listStackView.widthAnchor).isActive = true
            item.heightAnchor.constraint(equalToConstant: 52).isActive = true
        }
    }

    private func makeEmptyState() -> NSView {
        let container = NSView()
        container.translatesAutoresizingMaskIntoConstraints = false
        container.heightAnchor.constraint(equalToConstant: 140).isActive = true

        let icon = NSImageView()
        icon.image = NSImage(systemSymbolName: "tray", accessibilityDescription: nil)
        icon.symbolConfiguration = NSImage.SymbolConfiguration(pointSize: 28, weight: .light)
        icon.contentTintColor = .tertiaryLabelColor

        let label = NSTextField(labelWithString: "该日期暂无统计数据")
        label.font = NSFont.systemFont(ofSize: 13)
        label.textColor = .tertiaryLabelColor

        let stack = NSStackView(views: [icon, label])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 8
        container.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: container.centerYAnchor),
        ])
        return container
    }
}

// MARK: - Helper Views

class FlippedView: NSView {
    override var isFlipped: Bool {
        return true
    }
}

/// 圆角卡片背景（随外观自动切换颜色）
final class CardView: NSView {
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.cornerRadius = 16
        layer?.masksToBounds = true
        layer?.borderWidth = 0.5
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        wantsLayer = true
        layer?.cornerRadius = 16
        layer?.masksToBounds = true
        layer?.borderWidth = 0.5
    }

    override var wantsUpdateLayer: Bool { true }

    override func updateLayer() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            layer?.backgroundColor = NSColor.quaternarySystemFill.cgColor
            layer?.borderColor = NSColor.separatorColor.cgColor
        }
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }
}
