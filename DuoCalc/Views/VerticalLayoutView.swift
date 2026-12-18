import SwiftUI

struct VerticalLayoutView: View {
    let unfolded: Bool
    let halfFold: Bool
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
            // 右上角状态栏（摄像头、时间、网络、电量）占用的宽度，历史与切换按钮都要避开
            let statusInset = max(92.0, width * 0.15)
            let showModeSwitch = unfolded && !halfFold && landscape
            let theme = settings.theme

            VStack(spacing: 0) {
                ZStack(alignment: .top) {
                    // 最底层背景：轻点显示区弹出菜单；不放在父容器上，避免吞掉齿轮与历史行的点击
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture {
                            model.showDisplayMenu = true
                        }

                    VStack(spacing: 0) {
                        // 历史记录从更靠上的位置开始，最新一条在最下方
                        HistoryListView(scale: ui, trailingInset: statusInset)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                            .padding(.leading, showModeSwitch ? 0 : 48 * ui)
                            .padding(.top, showModeSwitch ? 46 * ui * 0.9 : 4)

                        DisplayView(scale: displayScale)
                            .padding(.leading, 56)
                            .padding(.trailing, 18)
                            .padding(.top, 2)
                            .padding(.bottom, 10)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                model.showDisplayMenu = true
                            }
                    }

                    // 顶栏按钮浮在最上层：左齿轮、右模式切换
                    HStack {
                        GearButton(scale: ui * (landscape ? 0.9 : 1.0))
                        Spacer()
                        if showModeSwitch {
                            ModeSwitchButton(scale: ui * (landscape ? 0.9 : 1.0))
                        }
                    }
                    .padding(.leading, 16)
                    .padding(.trailing, showModeSwitch ? statusInset : 16)
                    .padding(.top, 4)
                }
                .frame(height: topHeight)
                .frame(maxWidth: .infinity)
                .background(theme.background)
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
                    .padding(.leading, 8)
                    .padding(.bottom, 4)
                }
                if !keypadHidden {
                    keypad(landscape: landscape)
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
        if unfolded && !halfFold && landscape && model.mode == .scientific {
            ScientificKeypadView()
                .padding(.horizontal, 8)
                .padding(.bottom, 8)
                .padding(.top, 4)
        } else {
            BasicKeypadView()
        }
    }
}
