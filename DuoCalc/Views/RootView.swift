import SwiftUI

struct RootView: View {
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var model: CalculatorModel
    @Environment(\.horizontalSizeClass) private var hSize
    @Environment(\.verticalSizeClass) private var vSize
    @State private var halfFold = false
    @State private var isDuo = false

    var body: some View {
        // 外层 GeometryReader 读取真实安全区（状态栏/灵动岛），内层全屏铺开
        GeometryReader { outer in
            let safeInsets = outer.safeAreaInsets
            GeometryReader { geo in
                let unfolded = (hSize == .regular && vSize == .regular)
                VerticalLayoutView(unfolded: unfolded, halfFold: halfFold, isDuo: isDuo, safeInsets: safeInsets)
                    .frame(width: geo.size.width, height: geo.size.height)
                    .background(
                        ZStack {
                            // 背景图按展开状态选竖版/横版；无图主题回退渐变或纯色
                            ThemeBackgroundView(theme: settings.theme, unfolded: unfolded)
                            if settings.theme.snowEffect {
                                SnowView()
                            }
                        }
                        .ignoresSafeArea()
                    )
                    .modifier(HingeWatcher(halfFold: $halfFold, isDuo: $isDuo))
            }
            .ignoresSafeArea()
        }
        .fullScreenCover(isPresented: $model.showingSettings) {
            SettingsView()
        }
        .alert("确定清空全部历史？", isPresented: $model.showClearConfirm) {
            Button("清空", role: .destructive) { model.clearAll() }
            Button("取消", role: .cancel) {}
        } message: {
            Text("清空后无法恢复。")
        }
        .alert("插入备注", isPresented: $model.showNotePrompt) {
            TextField("备注内容", text: $model.noteDraft)
            Button("取消", role: .cancel) { model.noteDraft = "" }
            Button("确定") { model.commitNote() }
        }
        .overlay(alignment: .bottom) {
            if let toast = model.toast {
                Text(toast)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(settings.theme.background)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 9)
                    .background(Capsule().fill(settings.theme.displayText.opacity(0.92)))
                    .padding(.bottom, 44)
                    .transition(.opacity)
                    .allowsHitTesting(false)
            }
        }
    }
}

struct HingeWatcher: ViewModifier {
    @Binding var halfFold: Bool
    @Binding var isDuo: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 27.1, *) {
            content.onHingeChange { _, new in
                // 带铰链上下文即折叠屏设备（Duo）；普通 iPhone 的 hinge 为 nil
                if new.hinge != nil && !isDuo {
                    isDuo = true
                }
                let status = new.hinge?.status
                // 折叠合上（只用外屏）时锁定竖屏，展开后恢复旋转
                OrientationLock.shared.setFolded(status == .closed)
                let isHalf = status == .partiallyOpen
                if halfFold != isHalf {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        halfFold = isHalf
                    }
                }
            }
        } else {
            content
        }
    }
}
