import SwiftUI

struct BasicKeypadView: View {
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var model: CalculatorModel

    var body: some View {
        KeypadGrid(columns: 4,
                   rows: 5,
                   gap: 1,
                   cornerRadius: 0,
                   keys: keys,
                   theme: settings.theme) { key in
            model.press(key)
        }
        // 图片背景主题（如圣诞雪夜）让背景图从按键间隙透出；纯色主题保留分隔色
        .background(settings.theme.backgroundImage == nil ? settings.theme.separator : Color.clear)
    }

    private var keys: [GridKey] {
        let closable = model.canCloseParen
        return [
            GridKey(key: .clear, label: "C", col: 0, row: 0, style: .accent),
            GridKey(key: .divide, label: "÷", col: 1, row: 0, style: .accent),
            GridKey(key: .multiply, label: "×", col: 2, row: 0, style: .accent),
            GridKey(key: .backspace, label: "←", col: 3, row: 0, style: .accent),

            GridKey(key: .digit("7"), label: "7", col: 0, row: 1),
            GridKey(key: .digit("8"), label: "8", col: 1, row: 1),
            GridKey(key: .digit("9"), label: "9", col: 2, row: 1),
            GridKey(key: .subtract, label: "−", col: 3, row: 1, style: .accent),

            GridKey(key: .digit("4"), label: "4", col: 0, row: 2),
            GridKey(key: .digit("5"), label: "5", col: 1, row: 2),
            GridKey(key: .digit("6"), label: "6", col: 2, row: 2),
            GridKey(key: .add, label: "+", col: 3, row: 2, style: .accent),

            GridKey(key: .digit("1"), label: "1", col: 0, row: 3),
            GridKey(key: .digit("2"), label: "2", col: 1, row: 3),
            GridKey(key: .digit("3"), label: "3", col: 2, row: 3),
            GridKey(key: .equals, label: "=", col: 3, row: 3, rowSpan: 2, style: .accent),

            GridKey(key: closable ? .closeParen : .openParen, label: "( )", col: 0, row: 4, style: .function),
            GridKey(key: .digit("0"), label: "0", col: 1, row: 4),
            GridKey(key: .dot, label: ".", col: 2, row: 4)
        ]
    }
}
