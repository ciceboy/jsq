import SwiftUI

struct DisplayView: View {
    let scale: CGFloat
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var model: CalculatorModel

    private var theme: CalcTheme { settings.theme }

    var body: some View {
        VStack(alignment: .trailing, spacing: 3) {
            if !model.expressionText.isEmpty && model.expressionText != model.displayText {
                Text(model.expressionText)
                    .font(.system(size: 15 * scale * settings.fontScale, weight: .regular))
                    .foregroundColor(theme.historyText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }
            Text(model.displayText)
                .font(.system(size: 48 * scale * settings.fontScale, weight: .regular))
                .foregroundColor(theme.displayText)
                .lineLimit(1)
                .minimumScaleFactor(0.35)
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
    }
}
