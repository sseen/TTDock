//
//  ViewController.swift
//  TTDock
//
//  Created by x0s1n on 2025/12/08.
//  主窗口 - 显示统计和关于页面
//

import Cocoa

class ViewController: NSViewController, NSTabViewDelegate {
    // MARK: - UI 组件

    private var tabView: NSTabView!

    // 统计相关组件
    private var datePicker: NSDatePicker!
    private var chartView: BarChartView!
    private var totalLabel: NSTextField!
    private var listStackView: NSStackView!
    private var listScrollView: NSScrollView!

    // 状态
    private var selectedDate: Date = .init()

    // MARK: - Lifecycle

    override func loadView() {
        // 创建主视图
        view = NSView()
        view.wantsLayer = true
        // 设置默认大小
        view.frame = NSRect(x: 0, y: 0, width: 480, height: 450)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }

    override func viewWillAppear() {
        super.viewWillAppear()
        refreshStatistics()
    }

    // MARK: - Setup UI

    private func setupUI() {
        // 1. 创建 TabView
        tabView = NSTabView()
        tabView.translatesAutoresizingMaskIntoConstraints = false
        tabView.tabViewType = .topTabsBezelBorder
        view.addSubview(tabView)

        // TabView 约束：填满整个 ViewController，留出边距
        NSLayoutConstraint.activate([
            tabView.topAnchor.constraint(equalTo: view.topAnchor, constant: 10),
            tabView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 10),
            tabView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -10),
            tabView.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -10),
        ])

        // 2. 添加统计页面
        let statsItem = NSTabViewItem(identifier: "statistics")
        statsItem.label = "📊 统计"
        let statsView = createStatisticsView()
        statsItem.view = statsView
        tabView.addTabViewItem(statsItem)

        // 3. 添加关于页面
        let aboutItem = NSTabViewItem(identifier: "about")
        aboutItem.label = "ℹ️ 关于"
        let aboutView = createAboutView()
        aboutItem.view = aboutView
        tabView.addTabViewItem(aboutItem)

        // 默认选中
        tabView.selectTabViewItem(at: 0)

        // 设置代理以监听切换
        tabView.delegate = self
    }

    // MARK: - NSTabViewDelegate

    @objc func tabView(_: NSTabView, didSelect tabViewItem: NSTabViewItem?) {
        // 切换 Tab 时强制触发一次布局刷新，解决内容“不可见”或“偏移”问题
        view.window?.layoutIfNeeded()
        tabViewItem?.view?.layoutSubtreeIfNeeded()

        if tabViewItem?.identifier as? String == "statistics" {
            refreshStatistics()
        }
    }

    // MARK: - Statistics View Construction

    private func createStatisticsView() -> NSView {
        let container = NSView()
        container.translatesAutoresizingMaskIntoConstraints = false

        // --- 顶部工具栏 (日期控制) ---
        let toolbar = NSStackView()
        toolbar.translatesAutoresizingMaskIntoConstraints = false
        toolbar.orientation = .horizontal
        toolbar.spacing = 8
        toolbar.alignment = .centerY
        container.addSubview(toolbar)

        let prevButton = NSButton(title: "◀", target: self, action: #selector(previousDay))
        prevButton.bezelStyle = .rounded
        prevButton.font = NSFont.systemFont(ofSize: 15, weight: .bold)
        prevButton.widthAnchor.constraint(equalToConstant: 32).isActive = true

        datePicker = NSDatePicker()
        datePicker.datePickerStyle = .textFieldAndStepper
        datePicker.datePickerElements = .yearMonthDay
        datePicker.presentsCalendarOverlay = true
        datePicker.datePickerMode = .single
        datePicker.dateValue = selectedDate
        datePicker.maxDate = Date()
        datePicker.target = self
        datePicker.action = #selector(dateChanged)
        datePicker.widthAnchor.constraint(equalToConstant: 130).isActive = true

        let nextButton = NSButton(title: "▶", target: self, action: #selector(nextDay))
        nextButton.bezelStyle = .rounded
        nextButton.font = NSFont.systemFont(ofSize: 15, weight: .bold)
        nextButton.widthAnchor.constraint(equalToConstant: 32).isActive = true

        let todayButton = NSButton(title: "今天", target: self, action: #selector(goToToday))
        todayButton.bezelStyle = .rounded
        todayButton.widthAnchor.constraint(equalToConstant: 50).isActive = true

        let spacer = NSView() // 弹簧占位

        let refreshButton = NSButton(title: "刷新", target: self, action: #selector(refreshStatistics))
        refreshButton.bezelStyle = .rounded

        toolbar.addArrangedSubview(prevButton)
        toolbar.addArrangedSubview(datePicker)
        toolbar.addArrangedSubview(nextButton)
        toolbar.addArrangedSubview(todayButton)
        toolbar.addArrangedSubview(spacer)
        toolbar.addArrangedSubview(refreshButton)

        // --- 总计标签 ---
        totalLabel = NSTextField(labelWithString: "总计: --")
        totalLabel.translatesAutoresizingMaskIntoConstraints = false
        totalLabel.font = NSFont.systemFont(ofSize: 15, weight: .semibold)
        container.addSubview(totalLabel)

        let separator1 = NSBox()
        separator1.translatesAutoresizingMaskIntoConstraints = false
        separator1.boxType = .separator
        container.addSubview(separator1)

        // --- 图表区域 ---
        chartView = BarChartView()
        chartView.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(chartView)

        let separator2 = NSBox()
        separator2.translatesAutoresizingMaskIntoConstraints = false
        separator2.boxType = .separator
        container.addSubview(separator2)

        // --- 列表标题 ---
        let listTitle = NSTextField(labelWithString: "📋 详细列表")
        listTitle.translatesAutoresizingMaskIntoConstraints = false
        listTitle.font = NSFont.systemFont(ofSize: 12, weight: .medium)
        listTitle.textColor = .secondaryLabelColor
        container.addSubview(listTitle)

        // --- 列表区域 (ScrollView) ---
        listScrollView = NSScrollView()
        listScrollView.translatesAutoresizingMaskIntoConstraints = false
        listScrollView.hasVerticalScroller = true
        listScrollView.borderType = .noBorder
        listScrollView.drawsBackground = false

        listStackView = NSStackView()
        listStackView.orientation = .vertical
        listStackView.spacing = 6
        listStackView.alignment = .leading // 左对齐，配合宽度约束实现自适应

        let documentView = FlippedView()
        documentView.translatesAutoresizingMaskIntoConstraints = false
        documentView.addSubview(listStackView)
        listStackView.translatesAutoresizingMaskIntoConstraints = false

        // StackView 在 DocumentView 中的约束：
        // 顶部固定，左右尽可能贴边，底部由内容撑开
        NSLayoutConstraint.activate([
            listStackView.topAnchor.constraint(equalTo: documentView.topAnchor, constant: 0),
            listStackView.leadingAnchor.constraint(equalTo: documentView.leadingAnchor, constant: 0),
            listStackView.trailingAnchor.constraint(equalTo: documentView.trailingAnchor, constant: 0),
            // 不要约束 bottom，高度由 stackview 内容决定
        ])

        listScrollView.documentView = documentView

        // documentView 宽度跟随 ScrollView 的 clipView 宽度，实现自适应
        documentView.widthAnchor.constraint(equalTo: listScrollView.contentView.widthAnchor).isActive = true

        container.addSubview(listScrollView)

        // --- 整体布局约束 ---
        NSLayoutConstraint.activate([
            // Toolbar: 顶部，左右贴边
            toolbar.topAnchor.constraint(equalTo: container.topAnchor, constant: 12),
            toolbar.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 12),
            toolbar.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -12),
            toolbar.heightAnchor.constraint(equalToConstant: 30),

            // 总计标签: Toolbar 下方
            totalLabel.topAnchor.constraint(equalTo: toolbar.bottomAnchor, constant: 12),
            totalLabel.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
            totalLabel.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -16),

            // 分隔线1
            separator1.topAnchor.constraint(equalTo: totalLabel.bottomAnchor, constant: 8),
            separator1.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 12),
            separator1.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -12),
            separator1.heightAnchor.constraint(equalToConstant: 1),

            // 图表: 分隔线1 下方，固定高度
            chartView.topAnchor.constraint(equalTo: separator1.bottomAnchor, constant: 12),
            chartView.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 12),
            chartView.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -12),
            chartView.heightAnchor.constraint(equalToConstant: 130), // 固定高度，避免被压缩

            // 分隔线2
            separator2.topAnchor.constraint(equalTo: chartView.bottomAnchor, constant: 12),
            separator2.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 12),
            separator2.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -12),
            separator2.heightAnchor.constraint(equalToConstant: 1),

            // 列表标题
            listTitle.topAnchor.constraint(equalTo: separator2.bottomAnchor, constant: 12),
            listTitle.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),

            // ScrollView: 列表标题下方，填满剩余空间至底部
            listScrollView.topAnchor.constraint(equalTo: listTitle.bottomAnchor, constant: 8),
            listScrollView.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 12),
            listScrollView.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -12),
            listScrollView.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -12),
        ])

        return container
    }

    // MARK: - About View Construction

    private func createAboutView() -> NSView {
        let container = NSView()
        container.translatesAutoresizingMaskIntoConstraints = false

        let stack = NSStackView()
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.orientation = .vertical
        stack.spacing = 16
        stack.alignment = .centerX
        container.addSubview(stack)

        // 居中约束 - 同时限制边界防止贯穿
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            stack.widthAnchor.constraint(lessThanOrEqualTo: container.widthAnchor, constant: -40),
            stack.topAnchor.constraint(greaterThanOrEqualTo: container.topAnchor, constant: 20),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: container.bottomAnchor, constant: -20),
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: container.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: container.trailingAnchor, constant: -20),
        ])

        // 图标
        let iconView = NSImageView()
        iconView.image = NSApp.applicationIconImage
        iconView.imageScaling = .scaleProportionallyUpOrDown
        iconView.widthAnchor.constraint(equalToConstant: 80).isActive = true
        iconView.heightAnchor.constraint(equalToConstant: 80).isActive = true
        stack.addArrangedSubview(iconView)

        // 名称
        let appName = NSTextField(labelWithString: "TTDock")
        appName.font = NSFont.systemFont(ofSize: 24, weight: .bold)
        stack.addArrangedSubview(appName)

        // 版本
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        let versionLabel = NSTextField(labelWithString: "版本 \(version) (\(build))")
        versionLabel.textColor = .secondaryLabelColor
        stack.addArrangedSubview(versionLabel)

        // 描述
        let description = """
        TTDock 为 macOS Dock 提供 Windows 11 风格的点击切换功能。

        • 点击 Dock 图标隐藏/显示应用窗口
        • 支持自定义动效和速度
        • 统计每日隐藏次数
        """
        let descLabel = NSTextField(wrappingLabelWithString: description)
        descLabel.font = NSFont.systemFont(ofSize: 13)
        descLabel.alignment = .center
        // 设置最大宽度以便自动换行
        descLabel.widthAnchor.constraint(lessThanOrEqualToConstant: 300).isActive = true
        stack.addArrangedSubview(descLabel)

        // 占位
        stack.addArrangedSubview(NSView())

        // 版权
        let copyright = NSTextField(labelWithString: "© 2025 TTDock. All rights reserved.")
        copyright.font = NSFont.systemFont(ofSize: 11)
        copyright.textColor = .tertiaryLabelColor
        stack.addArrangedSubview(copyright)

        return container
    }

    // MARK: - Actions

    @objc private func dateChanged() {
        selectedDate = datePicker.dateValue
        refreshStatistics()
    }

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
    }

    private func updateDate(_ date: Date) {
        selectedDate = date
        datePicker.dateValue = selectedDate
        refreshStatistics()
    }

    // MARK: - Data Refresh

    @objc private func refreshStatistics() {
        // 确保 UI 元素已加载
        guard chartView != nil else { return }

        let stats = HideStatisticsManager.shared.getStatsForDate(selectedDate)

        // 1. 更新总计
        let total = stats.reduce(0) { $0 + $1.count }
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "M月d日"
        totalLabel.stringValue = "\(dateFormatter.string(from: selectedDate)) 总计: \(total) 次"

        // 2. 更新图表
        chartView.data = stats

        // 3. 更新列表
        listStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }

        if stats.isEmpty {
            // 空态占位：保持与有数据时类似的高度感和对齐
            let emptyContainer = NSView()
            emptyContainer.translatesAutoresizingMaskIntoConstraints = false
            listStackView.addArrangedSubview(emptyContainer)

            // 至少占据 200pt 高度以便垂直居中
            emptyContainer.heightAnchor.constraint(equalToConstant: 200).isActive = true
            emptyContainer.widthAnchor.constraint(equalTo: listStackView.widthAnchor).isActive = true

            let emptyLabel = NSTextField(labelWithString: "📅 该日期暂无统计数据")
            emptyLabel.translatesAutoresizingMaskIntoConstraints = false
            emptyLabel.textColor = .tertiaryLabelColor
            emptyLabel.font = NSFont.systemFont(ofSize: 14)
            emptyLabel.alignment = .center
            emptyContainer.addSubview(emptyLabel)

            NSLayoutConstraint.activate([
                emptyLabel.centerXAnchor.constraint(equalTo: emptyContainer.centerXAnchor),
                emptyLabel.centerYAnchor.constraint(equalTo: emptyContainer.centerYAnchor),
            ])
        } else {
            let maxCount = stats.first?.count ?? 1
            for stat in stats {
                let item = MainStatsItemView()
                item.translatesAutoresizingMaskIntoConstraints = false
                item.stat = stat
                item.maxCount = maxCount
                listStackView.addArrangedSubview(item)

                // 宽度撑满 StackView
                item.widthAnchor.constraint(equalTo: listStackView.widthAnchor).isActive = true
                item.heightAnchor.constraint(equalToConstant: 44).isActive = true
            }
        }

        // 触发布局刷新
        listStackView.layoutSubtreeIfNeeded()
        // 调整 DocumentView 大小以适应 StackView 内容
        if let docView = listScrollView.documentView {
            // 宽度匹配 ScrollView contentSize，高度匹配 StackView
            let contentH = listStackView.frame.height
            let minH = listScrollView.contentSize.height
            docView.frame.size = NSSize(width: listScrollView.contentSize.width, height: max(contentH, minH))

            // 还需要约束 DocumentView 中的 StackView 宽度
            // 我们可以通过约束 StackView 宽度等于 DocumentView 宽度来实现自适应
            // (已经在 setupUI 中大致做了，确切地说是 StackView.width == DocumentView.width)
        }
    }
}

// MARK: - MainStatsItemView

final class MainStatsItemView: NSView {
    var stat: DailyAppStats? { didSet { updateContent() }}
    var maxCount: Int = 1 { didSet { updateProgress() }}

    private let iconView = NSImageView()
    private let nameLabel = NSTextField(labelWithString: "")
    private let countLabel = NSTextField(labelWithString: "")
    private let progressBar = NSView()

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    private func setup() {
        wantsLayer = true
        layer?.cornerRadius = 6
        layer?.borderWidth = 1
        layer?.borderColor = NSColor.separatorColor.cgColor

        // 进度条背景 (在最底层)
        progressBar.wantsLayer = true
        progressBar.layer?.backgroundColor = NSColor.systemBlue.withAlphaComponent(0.15).cgColor
        progressBar.layer?.cornerRadius = 6
        addSubview(progressBar)

        // 图标
        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconView.imageScaling = .scaleProportionallyUpOrDown
        addSubview(iconView)

        // 名称
        nameLabel.translatesAutoresizingMaskIntoConstraints = false
        nameLabel.font = NSFont.systemFont(ofSize: 13, weight: .medium)
        nameLabel.lineBreakMode = .byTruncatingTail
        addSubview(nameLabel)

        // 计数
        countLabel.translatesAutoresizingMaskIntoConstraints = false
        countLabel.font = NSFont.monospacedDigitSystemFont(ofSize: 14, weight: .bold)
        countLabel.textColor = .systemBlue
        countLabel.alignment = .right
        addSubview(countLabel)

        // 布局 (Frame 布局在这里比较方便做进度条动画，或者用 AutoLayout 但进度条宽度动态变化)
        // 这里为了简单和性能，使用 Auto Layout 布局固定元素，进度条用 Frame 更新

        NSLayoutConstraint.activate([
            iconView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10),
            iconView.centerYAnchor.constraint(equalTo: centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 28),
            iconView.heightAnchor.constraint(equalToConstant: 28),

            countLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10),
            countLabel.centerYAnchor.constraint(equalTo: centerYAnchor),
            countLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 40),

            nameLabel.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 10),
            nameLabel.centerYAnchor.constraint(equalTo: centerYAnchor),
            nameLabel.trailingAnchor.constraint(equalTo: countLabel.leadingAnchor, constant: -10),
        ])
    }

    override func layout() {
        super.layout()
        updateProgress()
    }

    private func updateProgress() {
        guard let stat = stat, maxCount > 0 else { return }
        let ratio = CGFloat(stat.count) / CGFloat(maxCount)
        let w = bounds.width * ratio
        progressBar.frame = NSRect(x: 0, y: 0, width: w, height: bounds.height)
    }

    private func updateContent() {
        guard let stat = stat else { return }
        iconView.image = stat.appIcon
        nameLabel.stringValue = stat.appName
        countLabel.stringValue = "\(stat.count)"
        updateProgress()
    }
}

// MARK: - Helper Views

class FlippedView: NSView {
    override var isFlipped: Bool {
        return true
    }
}
