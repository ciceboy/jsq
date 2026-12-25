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
        .overlay {
            if model.showClearConfirm {
                ClearConfirmOverlay(theme: settings.theme) {
                    model.showClearConfirm = false
                    model.clearAll()
                } onCancel: {
                    model.showClearConfirm = false
                }
                .transition(.opacity)
                .animation(.easeOut(duration: 0.12), value: model.showClearConfirm)
            }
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

/// 清空历史确认弹窗：固定在屏幕上部，避免遮住下方键盘按钮
struct ClearConfirmOverlay: View {
    let theme: CalcTheme
    let onConfirm: () -> Void
    let onCancel: () -> Void

    var body: some View {
        ZStack(alignment: .top) {
            // 半透明遮罩，点空白处取消
            Color.black.opacity(0.32)
                .ignoresSafeArea()
                .onTapGesture(perform: onCancel)

            VStack(spacing: 14) {
                Text("确定清空全部历史？")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(theme.displayText)
                    .padding(.top, 20)

                Text("清空后无法恢复。")
                    .font(.system(size: 13))
                    .foregroundColor(theme.historyText)

                HStack(spacing: 12) {
                    Button(action: onCancel) {
                        Text("取消")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(theme.displayText)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(theme.functionKey)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Button(action: onConfirm) {
                        Text("清空")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(Color.red)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 18)
            }
            .frame(width: 280)
            .background(theme.background)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .shadow(color: .black.opacity(0.25), radius: 18, y: 8)
            .padding(.top, 90)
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
