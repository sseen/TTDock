//
//  GravityBallView.swift
//  TTDock
//
//  Created by TTDock on 2025/01/22.
//  重力球物理模拟视图 - 将统计数据以动态球体形式展示
//

import Cocoa

// MARK: - 球体结构

/// 表示一个物理模拟中的球体
struct Ball {
    var position: CGPoint // 当前位置（中心点）
    var velocity: CGVector // 速度向量
    var radius: CGFloat // 半径
    var mass: CGFloat // 质量（用于碰撞计算）
    var color: NSColor // 球体颜色
    let stat: DailyAppStats // 关联的统计数据

    /// 根据统计数据创建球体
    static func from(stat: DailyAppStats, maxCount: Int, in bounds: CGRect) -> Ball {
        // 计算半径：最小 25pt，最大 55pt
        let minRadius: CGFloat = 25
        let maxRadius: CGFloat = 55
        let ratio = CGFloat(stat.count) / CGFloat(max(maxCount, 1))
        let radius = minRadius + (maxRadius - minRadius) * sqrt(ratio)

        // 随机初始位置（在边界内）
        let x = CGFloat.random(in: (radius + 10) ... (bounds.width - radius - 10))
        let y = CGFloat.random(in: (bounds.height * 0.5) ... (bounds.height - radius - 10))

        // 随机初始速度
        let vx = CGFloat.random(in: -50 ... 50)
        let vy = CGFloat.random(in: -30 ... 30)

        // 提取主要颜色
        let color = stat.appIcon?.averageColor() ?? NSColor.systemBlue

        return Ball(
            position: CGPoint(x: x, y: y),
            velocity: CGVector(dx: vx, dy: vy),
            radius: radius,
            mass: radius * radius * .pi * 0.01, // 质量与面积成正比
            color: color,
            stat: stat
        )
    }
}

// MARK: - 重力球视图

/// 带物理模拟的重力球统计视图
final class GravityBallView: NSView {
    // MARK: - 物理常量

    private let gravity: CGFloat = 600 // 重力加速度 (pt/s²)
    private let damping: CGFloat = 0.995 // 速度阻尼（空气阻力）
    private let restitution: CGFloat = 0.75 // 碰撞弹性系数
    private let friction: CGFloat = 0.98 // 地面摩擦力

    // MARK: - 属性

    private var balls: [Ball] = []
    private var displayLink: CVDisplayLink?
    private var lastUpdateTime: CFTimeInterval = 0
    private var lastWindowOrigin: CGPoint = .zero
    private var isSimulating = false

    // 窗口移动检测
    private var windowMoveObserver: Any?

    /// 统计数据
    var data: [DailyAppStats] = [] {
        didSet {
            resetBalls()
        }
    }

    // MARK: - 初始化

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    deinit {
        stopSimulation()
        if let observer = windowMoveObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    private func setup() {
        wantsLayer = true
        layer?.cornerRadius = 8
        layer?.masksToBounds = true
    }

    // MARK: - 视图生命周期

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()

        if let window = window {
            lastWindowOrigin = window.frame.origin

            // 监听窗口移动
            windowMoveObserver = NotificationCenter.default.addObserver(
                forName: NSWindow.didMoveNotification,
                object: window,
                queue: .main
            ) { [weak self] _ in
                self?.handleWindowMove()
            }
        }
    }

    override func layout() {
        super.layout()
        // 当视图大小改变时，确保球体在边界内
        constrainBallsToBounds()
    }

    // MARK: - 绘制

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        // 绘制背景
        NSColor.windowBackgroundColor.withAlphaComponent(0.3).setFill()
        let bgPath = NSBezierPath(roundedRect: bounds, xRadius: 8, yRadius: 8)
        bgPath.fill()

        guard !balls.isEmpty else {
            drawEmptyState()
            return
        }

        // 绘制每个球
        for ball in balls {
            drawBall(ball)
        }
    }

    private func drawEmptyState() {
        let text = "暂无数据"
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 14),
            .foregroundColor: NSColor.tertiaryLabelColor,
        ]
        let size = text.size(withAttributes: attributes)
        let x = (bounds.width - size.width) / 2
        let y = (bounds.height - size.height) / 2
        text.draw(at: NSPoint(x: x, y: y), withAttributes: attributes)
    }

    private func drawBall(_ ball: Ball) {
        let rect = NSRect(
            x: ball.position.x - ball.radius,
            y: ball.position.y - ball.radius,
            width: ball.radius * 2,
            height: ball.radius * 2
        )

        // 绘制球体阴影
        let shadowRect = rect.offsetBy(dx: 2, dy: -2)
        NSColor.black.withAlphaComponent(0.15).setFill()
        NSBezierPath(ovalIn: shadowRect).fill()

        // 绘制球体背景（渐变效果）
        let ballPath = NSBezierPath(ovalIn: rect)

        // 使用应用主题色或默认渐变
        let baseColor = ball.color
        let gradient = NSGradient(
            starting: baseColor.withAlphaComponent(0.9),
            ending: baseColor.blended(withFraction: 0.3, of: NSColor.black) ?? baseColor
        )
        gradient?.draw(in: ballPath, angle: -45)

        // 绘制高光效果
        let highlightRect = NSRect(
            x: rect.minX + rect.width * 0.2,
            y: rect.minY + rect.height * 0.5,
            width: rect.width * 0.3,
            height: rect.height * 0.3
        )
        NSColor.white.withAlphaComponent(0.3).setFill()
        NSBezierPath(ovalIn: highlightRect).fill()

        // 绘制应用图标
        if let icon = ball.stat.appIcon {
            let iconSize = ball.radius * 1.2
            let iconRect = NSRect(
                x: ball.position.x - iconSize / 2,
                y: ball.position.y - iconSize / 2,
                width: iconSize,
                height: iconSize
            )
            icon.draw(in: iconRect)
        }

        // 绘制次数标签（小球上方）
        let countText = "\(ball.stat.count)"
        let countAttributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 10, weight: .bold),
            .foregroundColor: NSColor.white,
        ]
        let countSize = countText.size(withAttributes: countAttributes)

        // 标签背景
        let labelRect = NSRect(
            x: ball.position.x - countSize.width / 2 - 4,
            y: ball.position.y + ball.radius - 8,
            width: countSize.width + 8,
            height: countSize.height + 4
        )
        NSColor.black.withAlphaComponent(0.6).setFill()
        NSBezierPath(roundedRect: labelRect, xRadius: 6, yRadius: 6).fill()

        countText.draw(
            at: NSPoint(
                x: ball.position.x - countSize.width / 2,
                y: ball.position.y + ball.radius - 6
            ),
            withAttributes: countAttributes
        )
    }

    // MARK: - 物理模拟

    func startSimulation() {
        guard !isSimulating else { return }
        isSimulating = true
        lastUpdateTime = CACurrentMediaTime()

        // 使用 Timer 代替 CVDisplayLink，更简单可靠
        Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { [weak self] timer in
            guard let self = self, self.isSimulating else {
                timer.invalidate()
                return
            }
            self.updatePhysics()
        }
    }

    func stopSimulation() {
        isSimulating = false
    }

    private func updatePhysics() {
        let currentTime = CACurrentMediaTime()
        var deltaTime = currentTime - lastUpdateTime
        lastUpdateTime = currentTime

        // 限制 deltaTime 防止跳跃
        deltaTime = min(deltaTime, 1.0 / 30.0)

        // 更新每个球的物理状态
        for i in balls.indices {
            // 应用重力
            balls[i].velocity.dy -= gravity * deltaTime

            // 应用阻尼
            balls[i].velocity.dx *= damping
            balls[i].velocity.dy *= damping

            // 更新位置
            balls[i].position.x += balls[i].velocity.dx * deltaTime
            balls[i].position.y += balls[i].velocity.dy * deltaTime
        }

        // 处理边界碰撞
        handleBoundaryCollisions()

        // 处理球体间碰撞
        handleBallCollisions()

        // 请求重绘
        needsDisplay = true
    }

    private func handleBoundaryCollisions() {
        for i in balls.indices {
            let ball = balls[i]

            // 左边界
            if ball.position.x - ball.radius < 0 {
                balls[i].position.x = ball.radius
                balls[i].velocity.dx = abs(ball.velocity.dx) * restitution
            }

            // 右边界
            if ball.position.x + ball.radius > bounds.width {
                balls[i].position.x = bounds.width - ball.radius
                balls[i].velocity.dx = -abs(ball.velocity.dx) * restitution
            }

            // 下边界（地面）
            if ball.position.y - ball.radius < 0 {
                balls[i].position.y = ball.radius
                balls[i].velocity.dy = abs(ball.velocity.dy) * restitution
                // 地面摩擦
                balls[i].velocity.dx *= friction
            }

            // 上边界
            if ball.position.y + ball.radius > bounds.height {
                balls[i].position.y = bounds.height - ball.radius
                balls[i].velocity.dy = -abs(ball.velocity.dy) * restitution
            }
        }
    }

    private func handleBallCollisions() {
        for i in 0 ..< balls.count {
            for j in (i + 1) ..< balls.count {
                let dx = balls[j].position.x - balls[i].position.x
                let dy = balls[j].position.y - balls[i].position.y
                let distance = sqrt(dx * dx + dy * dy)
                let minDistance = balls[i].radius + balls[j].radius

                if distance < minDistance, distance > 0 {
                    // 碰撞检测成功，计算碰撞响应
                    let nx = dx / distance
                    let ny = dy / distance

                    // 相对速度
                    let dvx = balls[i].velocity.dx - balls[j].velocity.dx
                    let dvy = balls[i].velocity.dy - balls[j].velocity.dy
                    let dvn = dvx * nx + dvy * ny

                    // 只有相向运动时才处理碰撞
                    if dvn > 0 {
                        // 质量加权的冲量
                        let totalMass = balls[i].mass + balls[j].mass
                        let impulse = (1 + restitution) * dvn / totalMass

                        balls[i].velocity.dx -= impulse * balls[j].mass * nx
                        balls[i].velocity.dy -= impulse * balls[j].mass * ny
                        balls[j].velocity.dx += impulse * balls[i].mass * nx
                        balls[j].velocity.dy += impulse * balls[i].mass * ny
                    }

                    // 分离重叠的球体
                    let overlap = minDistance - distance
                    let separationX = overlap * nx * 0.5
                    let separationY = overlap * ny * 0.5
                    balls[i].position.x -= separationX
                    balls[i].position.y -= separationY
                    balls[j].position.x += separationX
                    balls[j].position.y += separationY
                }
            }
        }
    }

    // MARK: - 窗口移动响应

    private func handleWindowMove() {
        guard let window = window else { return }

        let newOrigin = window.frame.origin
        let delta = CGVector(
            dx: newOrigin.x - lastWindowOrigin.x,
            dy: newOrigin.y - lastWindowOrigin.y
        )

        // 将窗口移动转化为对球体的反向加速度
        let sensitivity: CGFloat = 3.0
        for i in balls.indices {
            balls[i].velocity.dx -= delta.dx * sensitivity
            balls[i].velocity.dy -= delta.dy * sensitivity
        }

        lastWindowOrigin = newOrigin
    }

    // MARK: - 球体管理

    private func resetBalls() {
        balls.removeAll()

        guard !data.isEmpty, bounds.width > 0, bounds.height > 0 else {
            needsDisplay = true
            return
        }

        let maxCount = data.first?.count ?? 1

        for stat in data.prefix(12) { // 最多显示 12 个球
            let ball = Ball.from(stat: stat, maxCount: maxCount, in: bounds)
            balls.append(ball)
        }

        needsDisplay = true
    }

    private func constrainBallsToBounds() {
        for i in balls.indices {
            // 确保球体在边界内
            balls[i].position.x = max(balls[i].radius, min(bounds.width - balls[i].radius, balls[i].position.x))
            balls[i].position.y = max(balls[i].radius, min(bounds.height - balls[i].radius, balls[i].position.y))
        }
    }

    // MARK: - 公开方法

    /// 给所有球体一个随机的冲击力（可用于"摇一摇"效果）
    func shake() {
        for i in balls.indices {
            balls[i].velocity.dx += CGFloat.random(in: -200 ... 200)
            balls[i].velocity.dy += CGFloat.random(in: 100 ... 300)
        }
    }
}

// MARK: - 扩展

extension NSImage {
    /// 计算图片的主色调（平均色）
    func averageColor() -> NSColor? {
        guard let cgImage = cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }

        let inputImage = CIImage(cgImage: cgImage)
        let extentVector = CIVector(x: inputImage.extent.origin.x,
                                    y: inputImage.extent.origin.y,
                                    z: inputImage.extent.size.width,
                                    w: inputImage.extent.size.height)

        guard let filter = CIFilter(name: "CIAreaAverage", parameters: [
            kCIInputImageKey: inputImage,
            kCIInputExtentKey: extentVector,
        ]) else { return nil }

        guard let outputImage = filter.outputImage else { return nil }

        var bitmap = [UInt8](repeating: 0, count: 4)
        let context = CIContext(options: [.workingColorSpace: kCFNull as Any])

        context.render(outputImage,
                       toBitmap: &bitmap,
                       rowBytes: 4,
                       bounds: CGRect(x: 0, y: 0, width: 1, height: 1),
                       format: .RGBA8,
                       colorSpace: nil)

        return NSColor(
            red: CGFloat(bitmap[0]) / 255.0,
            green: CGFloat(bitmap[1]) / 255.0,
            blue: CGFloat(bitmap[2]) / 255.0,
            alpha: CGFloat(bitmap[3]) / 255.0
        )
    }
}
