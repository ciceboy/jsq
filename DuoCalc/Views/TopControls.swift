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
