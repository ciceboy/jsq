import SwiftUI

struct VerticalLayoutView: View {
    let halfFold: Bool
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var model: CalculatorModel

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let height = geo.size.height
            let ui = min(max(width / 393.0, 1.0), 1.75)
            let keyRatio: CGFloat = halfFold ? 0.50 : 0.56
            let theme = settings.theme

            VStack(spacing: 0) {
                ZStack(alignment: .bottomTrailing) {
                    theme.background

                    VStack(spacing: 0) {
                        HStack {
                            GearButton(scale: ui)
                            Spacer()
                        }
                        .padding(.horizontal, 14 * ui)
                        .padding(.top, 10 * ui)
                        .padding(.bottom, 4 * ui)

                        HistoryListView(scale: ui)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    }

                    DisplayView(scale: ui)
                        .padding(.horizontal, 20 * ui)
                        .padding(.bottom, 12 * ui)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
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
