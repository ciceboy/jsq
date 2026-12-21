import SwiftUI

/// 下雪动画：TimelineView + Canvas 每帧绘制飘落雪花。
/// 画在背景之上、所有控件之下（allowsHitTesting(false)），不拦截点击、不遮挡数字。
struct SnowView: View {
    var flakeCount: Int = 60

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: false)) { timeline in
            Canvas { context, size in
                let t = timeline.date.timeIntervalSinceReferenceDate
                for i in 0..<flakeCount {
                    let seed = Double(i) + 0.5
                    let xBase = rand(seed, 12.9898, 43758.5453)
                    let speed = 42 + rand(seed, 78.233, 12345.678) * 58      // 下落速度 pt/s
                    let drift = (rand(seed, 39.425, 6789.123) - 0.5) * 70    // 横向摆动幅度
                    let phase = rand(seed, 3.77, 9876.54) * .pi * 2
                    let radius = 1.2 + rand(seed, 5.91, 3456.78) * 2.4
                    let opacity = 0.35 + rand(seed, 9.13, 8765.43) * 0.4

                    let cycle = max(size.height, 1) / speed
                    let y = (t / cycle).truncatingRemainder(dividingBy: 1) * (size.height + 40) - 20
                    let x = xBase * size.width + sin(t * 0.6 + phase) * drift

                    var ctx = context
                    ctx.opacity = opacity
                    ctx.fill(Path(ellipseIn: CGRect(x: x - radius, y: y - radius,
                                                    width: radius * 2, height: radius * 2)),
                             with: .color(.white))
                }
            }
        }
        .allowsHitTesting(false)
    }

    private func rand(_ seed: Double, _ a: Double, _ b: Double) -> Double {
        let v = sin(seed * a) * b
        return v - v.rounded(.down)
    }
}
