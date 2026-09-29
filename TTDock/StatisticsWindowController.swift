//
//  StatisticsWindowController.swift
//  TTDock
//
//  Created by TTDock on 2025/01/04.
//  隐藏统计功能 - 统计窗口界面
//

import Cocoa

// MARK: - 柱状图视图

/// 绘制统计柱状图的自定义视图
final class BarChartView: NSView {
    var data: [DailyAppStats] = [] {
        didSet { needsDisplay = true }
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        guard !data.isEmpty else {
            drawEmptyState()
            return
        }

        // 绘制背景
        // NSColor.windowBackgroundColor.setFill()
        // dirtyRect.fill()

        let maxCount = data.map { $0.count }.max() ?? 1
        let barWidth: CGFloat = 30
        let barSpacing: CGFloat = 15
        let bottomPadding: CGFloat = 50
        let topPadding: CGFloat = 20
        let leftPadding: CGFloat = 10

        let availableHeight = bounds.height - bottomPadding - topPadding

        for (index, stat) in data.prefix(8).enumerated() {
            let x = leftPadding + CGFloat(index) * (barWidth + barSpacing)
            let barHeight = (CGFloat(stat.count) / CGFloat(maxCount)) * availableHeight
            let y = bottomPadding

            // 绘制柱子
            let barRect = NSRect(x: x, y: y, width: barWidth, height: max(barHeight, 5))
            let barPath = NSBezierPath(roundedRect: barRect, xRadius: 4, yRadius: 4)

            // 渐变色
            let gradient = NSGradient(
                starting: NSColor.systemBlue.withAlphaComponent(0.8),
                ending: NSColor.systemBlue
            )
            gradient?.draw(in: barPath, angle: 90)

            // 绘制次数标签
            let countString = "\(stat.count)"
            let countAttributes: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 11, weight: .medium),
                .foregroundColor: NSColor.labelColor,
            ]
            let countSize = countString.size(withAttributes: countAttributes)
            let countX = x + (barWidth - countSize.width) / 2
            let countY = y + barHeight + 4
            countString.draw(at: NSPoint(x: countX, y: countY), withAttributes: countAttributes)

            // 绘制应用图标
            if let icon = stat.appIcon {
                let iconSize: CGFloat = 24
                let iconX = x + (barWidth - iconSize) / 2
                let iconY = bottomPadding - iconSize - 8
                icon.draw(in: NSRect(x: iconX, y: iconY, width: iconSize, height: iconSize))
            }

            // 绘制应用名（简短）
            let shortName = String(stat.appName.prefix(5))
            let nameAttributes: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 9),
                .foregroundColor: NSColor.secondaryLabelColor,
            ]
            let nameSize = shortName.size(withAttributes: nameAttributes)
            let nameX = x + (barWidth - nameSize.width) / 2
            shortName.draw(at: NSPoint(x: nameX, y: 4), withAttributes: nameAttributes)
        }
    }

    private func drawEmptyState() {
        let text = "暂无统计数据"
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 14),
            .foregroundColor: NSColor.tertiaryLabelColor,
        ]
        let size = text.size(withAttributes: attributes)
        let x = (bounds.width - size.width) / 2
        let y = (bounds.height - size.height) / 2
        text.draw(at: NSPoint(x: x, y: y), withAttributes: attributes)
    }
}

// MARK: - 统计列表项视图

final class StatsListItemView: NSView {
    private let cardView = NSView()
    private let iconView = NSImageView()
    private let nameLabel = NSTextField(labelWithString: "")
    private let countLabel = NSTextField(labelWithString: "")
    private let trackView = NSView()
    private let fillView = NSView()
    private var tint: NSColor = .controlAccentColor

    var stat: DailyAppStats? {
        didSet { updateUI() }
    }

    var maxCount: Int = 1 {
        didSet { needsLayout = true }
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupUI()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }

    private func setupUI() {
        for v in [cardView, trackView, fillView] {
            v.wantsLayer = true
        }
        addSubview(cardView)

        iconView.imageScaling = .scaleProportionallyUpOrDown
        addSubview(iconView)

        nameLabel.font = NSFont.systemFont(ofSize: 13, weight: .medium)
        nameLabel.textColor = .labelColor
        nameLabel.lineBreakMode = .byTruncatingTail
        addSubview(nameLabel)

        countLabel.font = NSFont.monospacedDigitSystemFont(ofSize: 14, weight: .semibold)
        countLabel.textColor = .labelColor
        countLabel.alignment = .right
        addSubview(countLabel)

        addSubview(trackView)
        addSubview(fillView)
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        applyColors()
    }

    override func layout() {
        super.layout()

        let w = bounds.width
        let h = bounds.height
        cardView.frame = bounds

        let iconSize: CGFloat = 32
        iconView.frame = NSRect(x: 12, y: (h - iconSize) / 2, width: iconSize, height: iconSize)

        let countWidth: CGFloat = 64
        countLabel.frame = NSRect(x: w - countWidth - 14, y: (h - 20) / 2, width: countWidth, height: 20)

        // 名称 + 进度条 作为一组垂直居中
        let contentX = iconView.frame.maxX + 12
        let contentW = max(countLabel.frame.minX - contentX - 12, 0)
        let barH: CGFloat = 5
        let gap: CGFloat = 6
        let nameH: CGFloat = 18
        let bottom = (h - (nameH + gap + barH)) / 2
        trackView.frame = NSRect(x: contentX, y: bottom, width: contentW, height: barH)
        nameLabel.frame = NSRect(x: contentX, y: bottom + barH + gap, width: contentW, height: nameH)

        var fillW: CGFloat = 0
        if let stat = stat, maxCount > 0 {
            let ratio = CGFloat(stat.count) / CGFloat(maxCount)
            fillW = min(contentW, max(contentW * ratio, 6))
        }
        fillView.frame = NSRect(x: contentX, y: bottom, width: fillW, height: barH)

        applyColors()
    }

    private func applyColors() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            cardView.layer?.backgroundColor = NSColor.quaternarySystemFill.cgColor
            cardView.layer?.cornerRadius = 12
            trackView.layer?.backgroundColor = NSColor.labelColor.withAlphaComponent(0.08).cgColor
            trackView.layer?.cornerRadius = 2.5
            fillView.layer?.backgroundColor = tint.cgColor
            fillView.layer?.cornerRadius = 2.5
        }
    }

    /// 取图标主色作为进度条颜色；过白/过黑时退回系统强调色，保证可见
    private static func barTint(for icon: NSImage?) -> NSColor {
        guard let color = icon?.averageColor()?.usingColorSpace(.sRGB) else { return .controlAccentColor }
        let b = color.brightnessComponent
        return (b > 0.92 || b < 0.08) ? .controlAccentColor : color
    }

    private func updateUI() {
        guard let stat = stat else { return }
        iconView.image = stat.appIcon
        nameLabel.stringValue = stat.appName
        countLabel.stringValue = "\(stat.count) 次"
        tint = Self.barTint(for: stat.appIcon)
        needsLayout = true
    }
}

// MARK: - 统计窗口控制器

final class StatisticsWindowController: NSWindowController {
    // MARK: - 单例

    private static var sharedInstance: StatisticsWindowController?

    static func showStatistics() {
        if sharedInstance == nil {
            sharedInstance = StatisticsWindowController()
        }
        sharedInstance?.showWindow(nil)
        sharedInstance?.window?.makeKeyAndOrderFront(nil)
        sharedInstance?.refreshData() // 每次打开时刷新数据
        NSApp.activate(ignoringOtherApps: true)
    }

    // MARK: - 属性

    private var datePicker: NSDatePicker!
    private var chartView: BarChartView!
    private var gravityBallView: GravityBallView!
    private var viewModeSegment: NSSegmentedControl!
    private var totalLabel: NSTextField!
    private var listStackView: NSStackView!
    private var scrollView: NSScrollView!

    private var selectedDate: Date = .init() {
        didSet { refreshData() }
    }

    // MARK: - 初始化

    convenience init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 500, height: 450),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "隐藏统计"
        window.center()

        self.init(window: window)
        setupUI()
        refreshData()
    }

    // MARK: - UI 设置

    private func setupUI() {
        guard let window = window else { return }

        let contentView = NSView(frame: window.contentView!.bounds)
        contentView.autoresizingMask = [.width, .height]

        var y: CGFloat = 410

        // === 标题区域 ===
        let titleLabel = NSTextField(labelWithString: "📊 隐藏统计")
        titleLabel.font = NSFont.systemFont(ofSize: 18, weight: .semibold)
        titleLabel.frame = NSRect(x: 20, y: y, width: 150, height: 24)
        contentView.addSubview(titleLabel)

        // 日期选择器（点击弹出日历）
        datePicker = NSDatePicker()
        datePicker.datePickerStyle = .textFieldAndStepper
        datePicker.datePickerElements = .yearMonthDay
        datePicker.presentsCalendarOverlay = true
        datePicker.datePickerMode = .single
        datePicker.dateValue = selectedDate
        datePicker.maxDate = Date()
        datePicker.frame = NSRect(x: 350, y: y, width: 130, height: 24)
        datePicker.target = self
        datePicker.action = #selector(dateChanged(_:))
        contentView.addSubview(datePicker)

        y -= 35

        // 今日/当日导航按钮
        let todayButton = NSButton(title: "今天", target: self, action: #selector(goToToday(_:)))
        todayButton.bezelStyle = .rounded
        todayButton.frame = NSRect(x: 20, y: y, width: 60, height: 24)
        contentView.addSubview(todayButton)

        let prevButton = NSButton(title: "◀", target: self, action: #selector(previousDay(_:)))
        prevButton.bezelStyle = .rounded
        prevButton.frame = NSRect(x: 350, y: y, width: 30, height: 24)
        contentView.addSubview(prevButton)

        let nextButton = NSButton(title: "▶", target: self, action: #selector(nextDay(_:)))
        nextButton.bezelStyle = .rounded
        nextButton.frame = NSRect(x: 385, y: y, width: 30, height: 24)
        contentView.addSubview(nextButton)

        // 清除按钮
        let clearButton = NSButton(title: "清除全部", target: self, action: #selector(clearAllData(_:)))
        clearButton.bezelStyle = .rounded
        clearButton.frame = NSRect(x: 420, y: y, width: 60, height: 24)
        contentView.addSubview(clearButton)

        y -= 15

        // === 分隔线 ===
        let separator = NSBox()
        separator.boxType = .separator
        separator.frame = NSRect(x: 20, y: y, width: 460, height: 1)
        contentView.addSubview(separator)

        y -= 30

        // === 视图模式切换 ===
        viewModeSegment = NSSegmentedControl(labels: ["📊 柱状图", "🎱 重力球"], trackingMode: .selectOne, target: self, action: #selector(viewModeChanged(_:)))
        viewModeSegment.selectedSegment = 0
        viewModeSegment.frame = NSRect(x: 150, y: y, width: 200, height: 24)
        contentView.addSubview(viewModeSegment)

        y -= 150

        // === 图表区域 ===
        chartView = BarChartView(frame: NSRect(x: 20, y: y, width: 460, height: 140))
        chartView.autoresizingMask = [.width]
        contentView.addSubview(chartView)

        // === 重力球视图 ===
        gravityBallView = GravityBallView(frame: NSRect(x: 20, y: y, width: 460, height: 140))
        gravityBallView.autoresizingMask = [.width]
        gravityBallView.isHidden = true
        contentView.addSubview(gravityBallView)

        y -= 15

        // === 分隔线 ===
        let separator2 = NSBox()
        separator2.boxType = .separator
        separator2.frame = NSRect(x: 20, y: y, width: 460, height: 1)
        contentView.addSubview(separator2)

        y -= 30

        // === 总计 ===
        totalLabel = NSTextField(labelWithString: "今日总计: 0 次")
        totalLabel.font = NSFont.systemFont(ofSize: 14, weight: .medium)
        totalLabel.frame = NSRect(x: 20, y: y, width: 200, height: 20)
        contentView.addSubview(totalLabel)

        y -= 20

        // === 列表标题 ===
        let listTitleLabel = NSTextField(labelWithString: "📋 详细列表")
        listTitleLabel.font = NSFont.systemFont(ofSize: 12, weight: .medium)
        listTitleLabel.textColor = .secondaryLabelColor
        listTitleLabel.frame = NSRect(x: 20, y: y, width: 100, height: 16)
        contentView.addSubview(listTitleLabel)

        y -= 20

        // === 列表区域 ===
        scrollView = NSScrollView(frame: NSRect(x: 20, y: 15, width: 460, height: y - 15))
        scrollView.autoresizingMask = [.width, .height]
        scrollView.hasVerticalScroller = true
        scrollView.borderType = .noBorder
        scrollView.drawsBackground = false

        listStackView = NSStackView()
        listStackView.orientation = .vertical
        listStackView.spacing = 6
        listStackView.alignment = .centerX
        listStackView.translatesAutoresizingMaskIntoConstraints = false

        // 使用 FlippedView 让内容从顶部开始显示
        let documentView = NSView()
        documentView.translatesAutoresizingMaskIntoConstraints = false
        documentView.addSubview(listStackView)

        scrollView.documentView = documentView

        contentView.addSubview(scrollView)

        window.contentView = contentView
    }

    // MARK: - 数据刷新

    func refreshData() {
        let stats = HideStatisticsManager.shared.getStatsForDate(selectedDate)

        // 更新图表和重力球视图
        chartView.data = stats
        gravityBallView.data = stats

        // 更新总计
        let total = stats.reduce(0) { $0 + $1.count }
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "M月d日"
        let dateString = dateFormatter.string(from: selectedDate)
        totalLabel.stringValue = "\(dateString) 总计: \(total) 次"

        // 更新列表
        listStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }

        let maxCount = stats.first?.count ?? 1 // 最大次数（用于进度条）

        for stat in stats {
            let itemView = StatsListItemView(frame: NSRect(x: 0, y: 0, width: 440, height: 44))
            itemView.maxCount = maxCount
            itemView.stat = stat
            itemView.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                itemView.widthAnchor.constraint(equalToConstant: 440),
                itemView.heightAnchor.constraint(equalToConstant: 44),
            ])
            listStackView.addArrangedSubview(itemView)
        }

        // 更新日期选择器
        datePicker.dateValue = selectedDate
    }

    // MARK: - 操作

    @objc private func dateChanged(_ sender: NSDatePicker) {
        selectedDate = sender.dateValue
    }

    @objc private func goToToday(_: NSButton) {
        selectedDate = Date()
    }

    @objc private func previousDay(_: NSButton) {
        if let newDate = Calendar.current.date(byAdding: .day, value: -1, to: selectedDate) {
            selectedDate = newDate
        }
    }

    @objc private func nextDay(_: NSButton) {
        if let newDate = Calendar.current.date(byAdding: .day, value: 1, to: selectedDate),
           newDate <= Date()
        {
            selectedDate = newDate
        }
    }

    @objc private func clearAllData(_: NSButton) {
        let alert = NSAlert()
        alert.messageText = "确定清除全部统计数据？"
        alert.informativeText = "此操作不可撤销。"
        alert.alertStyle = .warning
        alert.addButton(withTitle: "清除")
        alert.addButton(withTitle: "取消")

        if alert.runModal() == .alertFirstButtonReturn {
            HideStatisticsManager.shared.clearAllRecords()
            refreshData()
        }
    }

    @objc private func viewModeChanged(_ sender: NSSegmentedControl) {
        let isGravityMode = sender.selectedSegment == 1
        chartView.isHidden = isGravityMode
        gravityBallView.isHidden = !isGravityMode

        if isGravityMode {
            gravityBallView.startSimulation()
        } else {
            gravityBallView.stopSimulation()
        }
    }
}
