import SwiftUI

struct VerticalLayoutView: View {
    let unfolded: Bool
    let halfFold: Bool
    let isDuo: Bool
    var safeInsets: EdgeInsets = EdgeInsets()
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var model: CalculatorModel
    @State private var keypadHidden = false

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let height = geo.size.height
            let landscape = width > height

            // 竖屏按尺寸温和放大；横屏受高度约束，避免整体过大
            let ui: CGFloat = landscape
                ? min(max(min(width / 852.0, height / 393.0), 0.85), 1.2)
                : min(max(min(width / 430.0, height / 760.0), 1.0), 1.45)

            let baseRatio: CGFloat = halfFold ? 0.50 : 0.56
            let topHeight = keypadHidden ? height : height * (1.0 - baseRatio)
            let displayScale = ui * (landscape ? 0.85 : 1.0)
            // 折叠屏 Duo 右上角有摄像头/时间/网络，历史要避开；普通 iPhone 不需要。
            // 展开竖屏时状态栏仍在顶部，额外留顶部空间并加大右侧避让。
            let statusInset: CGFloat = isDuo ? max(120.0, min(width * 0.17, 180.0)) : 0
            let topInset: CGFloat = (isDuo && unfolded && !landscape) ? max(48.0, height * 0.05) : 0
            // 普通 iPhone 横屏时灵动岛在侧边，左右各留出安全区
            let hSafe: Bool = landscape && !isDuo
            let safeLeading: CGFloat = hSafe ? safeInsets.leading : 0
            let safeTrailing: CGFloat = hSafe ? safeInsets.trailing : 0
            let theme = settings.theme

            VStack(spacing: 0) {
                ZStack(alignment: .top) {
                    // 历史与结果整块区域都可轻点弹出菜单；行点击与顶部按钮在手势优先级上更高
                    VStack(spacing: 0) {
                        // 历史记录从更靠上的位置开始，最新一条在最下方
                        HistoryListView(scale: ui, trailingInset: statusInset + safeTrailing)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                            .padding(.leading, 48 * ui + safeLeading)
                            .padding(.top, max(4 + topInset, (isDuo ? 0 : safeInsets.top) + 4))

                        DisplayView(scale: displayScale)
                            .padding(.leading, 56)
                            .padding(.trailing, 18 + safeTrailing)
                            .padding(.top, 2)
                            .padding(.bottom, 10)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        model.showDisplayMenu = true
                    }

                    // 顶栏按钮浮在最上层：左上角齿轮（模式随横竖屏自动切换，不再有模式按钮）
                    HStack {
                        GearButton(scale: ui * (landscape ? 0.9 : 1.0))
                        Spacer()
                    }
                    .padding(.leading, 16 + safeLeading)
                    .padding(.trailing, 16 + safeTrailing)
                    .padding(.top, max(14, (isDuo ? 0 : safeInsets.top) + 4))
                }
                .frame(height: topHeight)
                .frame(maxWidth: .infinity)
                // 不再铺主题底色：让 RootView 的背景图/雪/主题色透上来
                .overlay(alignment: .bottomLeading) {
                    Button {
                        keypadHidden.toggle()
                    } label: {
                        Image(systemName: keypadHidden ? "chevron.up" : "chevron.down")
                            .font(.system(size: 15 * ui, weight: .semibold))
                            .foregroundColor(theme.historyText)
                            .frame(width: 40 * ui, height: 40 * ui)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .padding(.leading, 8 + safeLeading)
                    .padding(.bottom, 4)
                }
                if !keypadHidden {
                    keypad(landscape: landscape)
                        .padding(.leading, safeLeading)
                        .padding(.trailing, safeTrailing)
                        .frame(height: height * baseRatio)
                }
            }
            .animation(.easeInOut(duration: 0.22), value: keypadHidden)
        }
        .confirmationDialog("",
                            isPresented: $model.showDisplayMenu,
                            titleVisibility: .hidden) {
            Button("求和") { model.sumAll() }
            Button("清空", role: .destructive) { model.requestClear() }
            Button("取消", role: .cancel) {}
        }
    }

    @ViewBuilder
    private func keypad(landscape: Bool) -> some View {
        // 自动切换：横屏科学计算器，竖屏普通计算器
        if landscape {
            ScientificKeypadView()
                .padding(.horizontal, 8)
                .padding(.bottom, 8)
                .padding(.top, 4)
        } else {
            BasicKeypadView()
        }
    }
}
