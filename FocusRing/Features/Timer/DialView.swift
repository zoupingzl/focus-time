import SwiftUI

/// 可视化表盘：一圈 60 分钟，拖动设时长，扇形表示剩余/所选时间。
/// 这是整个 App 的核心控件，独立成 View 以便小组件和 Watch 复用绘制逻辑。
struct DialView: View {
    /// 当前显示的分钟数（0...180）
    var minutes: Double
    var color: Color
    /// 是否允许拖动设时长（计时中禁用）
    var isInteractive: Bool
    var onMinutesChanged: (Int) -> Void = { _ in }

    private let maxMinutes = 180.0

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            ZStack {
                ticks(size: size)
                sector(size: size)
                hand(size: size)
            }
            .frame(width: size, height: size)
            .contentShape(Circle())
            .gesture(dragGesture(size: size), including: isInteractive ? .all : .none)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    // MARK: - 绘制

    /// 60 个分钟刻度，每 5 分钟一根长刻度。
    private func ticks(size: CGFloat) -> some View {
        ForEach(0..<60, id: \.self) { i in
            let isMajor = i % 5 == 0
            Capsule()
                .fill(Color.secondary.opacity(isMajor ? 0.7 : 0.3))
                .frame(width: isMajor ? 3 : 1.5, height: isMajor ? 14 : 8)
                .offset(y: -size / 2 + 12)
                .rotationEffect(.degrees(Double(i) * 6))
        }
    }

    /// 扇形填充：第一圈正常色，超过 60 分钟的第二圈颜色加深叠加。
    private func sector(size: CGFloat) -> some View {
        ZStack {
            Circle()
                .fill(color.opacity(0.18))
                .padding(28)
            SectorShape(fraction: min(minutes, 60) / 60)
                .fill(color.opacity(0.85))
                .padding(28)
            if minutes > 60 {
                SectorShape(fraction: min(minutes - 60, 60) / 60)
                    .fill(color)
                    .padding(28)
            }
        }
    }

    /// 指针，指向当前分钟刻度。
    private func hand(size: CGFloat) -> some View {
        Capsule()
            .fill(Color.primary)
            .frame(width: 4, height: size / 2 - 34)
            .offset(y: -(size / 2 - 34) / 2)
            .rotationEffect(.degrees(minutes.truncatingRemainder(dividingBy: 60) * 6))
    }

    // MARK: - 手势

    private func dragGesture(size: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                let center = CGPoint(x: size / 2, y: size / 2)
                let dx = value.location.x - center.x
                let dy = value.location.y - center.y
                // atan2 转成「12 点方向为 0、顺时针」的角度
                var angle = atan2(dx, -dy) * 180 / .pi
                if angle < 0 { angle += 360 }
                var picked = Int((angle / 6).rounded())
                if picked == 0 { picked = 60 }
                // 在当前整圈基础上微调，跨圈拖动由快捷键/长按处理，避免跳变
                let base = Int(minutes) / 60 * 60
                let total = min(Int(maxMinutes), max(1, base + picked))
                if total != Int(minutes) {
                    if total % 5 == 0 {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    }
                    onMinutesChanged(total)
                }
            }
    }
}

/// 从 12 点方向顺时针扫过的扇形。
struct SectorShape: Shape {
    var fraction: Double   // 0...1

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        path.move(to: center)
        path.addArc(
            center: center,
            radius: min(rect.width, rect.height) / 2,
            startAngle: .degrees(-90),
            endAngle: .degrees(-90 + 360 * min(max(fraction, 0), 1)),
            clockwise: false
        )
        path.closeSubpath()
        return path
    }
}
