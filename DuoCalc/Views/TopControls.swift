import SwiftUI

struct GearButton: View {
    let scale: CGFloat
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var model: CalculatorModel

    var body: some View {
        Button {
            model.showingSettings = true
        } label: {
            ZStack {
                Circle()
                    .fill(settings.theme.iconBackground)
                    .frame(width: 40 * scale, height: 40 * scale)
                Image(systemName: "gearshape")
                    .font(.system(size: 18 * scale, weight: .regular))
                    .foregroundColor(settings.theme.displayText)
            }
        }
        .buttonStyle(.plain)
    }
}

struct ModeSwitchButton: View {
    let scale: CGFloat
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var model: CalculatorModel

    var body: some View {
        Menu {
            Button {
                model.setMode(.basic)
            } label: {
                Label("普通计算器", systemImage: model.mode == .basic ? "checkmark" : "circle")
            }
            Button {
                model.setMode(.scientific)
            } label: {
                Label("科学计算器", systemImage: model.mode == .scientific ? "checkmark" : "circle")
            }
        } label: {
            ZStack {
                Circle()
                    .fill(settings.theme.iconBackground)
                    .frame(width: 40 * scale, height: 40 * scale)
                Image(systemName: "plus.forwardslash.minus")
                    .font(.system(size: 16 * scale, weight: .medium))
                    .foregroundColor(settings.theme.displayText)
            }
        }
        .buttonStyle(.plain)
    }
}
