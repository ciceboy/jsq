import SwiftUI

struct VerticalLayoutView: View {
    let halfFold: Bool
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var model: CalculatorModel

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let height = geo.size.height
            let landscape = width > height

            // 竖屏按宽度放大；横屏折叠时高度很矮，改为同时受高度约束，避免整体过大
            let ui: CGFloat = landscape
                ? min(max(min(width / 852.0, height / 393.0), 0.85), 1.2)
                : min(max(width / 393.0, 1.0), 1.75)

            // 横屏时键盘只占一半，把上部显示区留出来放历史与结果
            let keyRatio: CGFloat = landscape ? 0.50 : (halfFold ? 0.50 : 0.56)
            let displayScale = ui * (landscape ? 0.72 : 1.0)
            let theme = settings.theme

            VStack(spacing: 0) {
                VStack(spacing: 0) {
                    HStack {
                        GearButton(scale: ui * (landscape ? 0.9 : 1.0))
                        Spacer()
                    }
                    .padding(.leading, (landscape ? 16 : 14) * ui)
                    .padding(.trailing, (landscape ? 16 : 14) * ui)
                    .padding(.top, landscape ? 20 : 10 * ui)
                    .padding(.bottom, landscape ? 2 : 4 * ui)

                    // 历史列表独占剩余空间，底部不再与结果重叠
                    HistoryListView(scale: ui,
                                    compact: landscape,
                                    trailingInset: landscape ? 62 * ui : 0)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)

                    DisplayView(scale: displayScale)
                        .padding(.horizontal, (landscape ? 16 : 20) * ui)
                        .padding(.top, landscape ? 2 : 4 * ui)
                        .padding(.bottom, landscape ? 8 : 12 * ui)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(theme.background)
                .contentShape(Rectangle())
                .onTapGesture {
                    model.showDisplayMenu = true
                }

                BasicKeypadView()
                    .frame(height: height * keyRatio)
            }
        }
        .confirmationDialog("",
                            isPresented: $model.showDisplayMenu,
                            titleVisibility: .hidden) {
            Button("求和") { model.sumAll() }
            Button("清空", role: .destructive) { model.requestClear() }
            Button("取消", role: .cancel) {}
        }
    }
}
