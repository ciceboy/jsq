import SwiftUI

struct LandscapeLayoutView: View {
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var model: CalculatorModel

    var body: some View {
        Group {
            if #available(iOS 27.1, *) {
                ArrangementView {
                    HistoryPaneView()
                } secondary: {
                    CalculatorPaneView()
                }
                .arrangementViewStyle(.split)
                .splitArrangementLayoutRatio(0.42)
            } else {
                HStack(spacing: 0) {
                    HistoryPaneView()
                    CalculatorPaneView()
                }
            }
        }
        .background(settings.theme.background.ignoresSafeArea())
    }
}

struct HistoryPaneView: View {
    @EnvironmentObject private var settings: SettingsStore

    var body: some View {
        GeometryReader { geo in
            let ui = min(max(geo.size.width / 320.0, 1.0), 1.5)
            VStack(spacing: 0) {
                HStack {
                    GearButton(scale: ui)
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 6)

                HistoryListView(scale: ui)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .background(settings.theme.background)
        }
    }
}

struct CalculatorPaneView: View {
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var model: CalculatorModel

    var body: some View {
        GeometryReader { geo in
            let ui = min(max(geo.size.width / 480.0, 1.0), 1.4)
            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    ModeSwitchButton(scale: ui)
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)

                DisplayView(scale: ui)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 6)
                    .frame(maxHeight: .infinity, alignment: .bottom)

                keypad
                    .frame(height: geo.size.height * 0.60)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 12)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .background(settings.theme.background)
        }
    }

    @ViewBuilder
    private var keypad: some View {
        if model.mode == .scientific {
            ScientificKeypadView()
        } else {
            BasicKeypadView()
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .background(settings.theme.separator.opacity(0))
        }
    }
}
