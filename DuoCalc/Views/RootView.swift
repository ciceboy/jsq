import SwiftUI

struct RootView: View {
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var model: CalculatorModel
    @Environment(\.horizontalSizeClass) private var hSize
    @Environment(\.verticalSizeClass) private var vSize
    @State private var halfFold = false

    var body: some View {
        GeometryReader { geo in
            let isLandscapeWide = (hSize == .regular && vSize == .regular && geo.size.width > geo.size.height)
            Group {
                if isLandscapeWide {
                    LandscapeLayoutView()
                } else {
                    VerticalLayoutView(halfFold: halfFold)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .background(settings.theme.background.ignoresSafeArea())
            .modifier(HingeWatcher(halfFold: $halfFold))
        }
        .ignoresSafeArea()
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

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 27.1, *) {
            content.onHingeChange { _, new in
                let isHalf = new.hinge?.status == .partiallyOpen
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
