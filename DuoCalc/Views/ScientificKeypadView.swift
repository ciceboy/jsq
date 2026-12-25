import SwiftUI

struct ScientificKeypadView: View {
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var model: CalculatorModel

    var body: some View {
        KeypadGrid(columns: 10,
                   rows: 5,
                   gap: 10,
                   cornerRadius: 15,
                   keys: keys,
                   theme: settings.theme) { key in
            model.press(key)
        }
        .padding(EdgeInsets(top: 4, leading: 6, bottom: 10, trailing: 6))
    }

    private var keys: [GridKey] {
        let second = model.secondActive
        let trig = second ? ["sin⁻¹", "cos⁻¹", "tan⁻¹"] : ["sin", "cos", "tan"]
        let trigInsert = second ? ["asin(", "acos(", "atan("] : ["sin(", "cos(", "tan("]
        let hypo = second ? ["sinh⁻¹", "cosh⁻¹", "tanh⁻¹"] : ["sinh", "cosh", "tanh"]
        let hypoInsert = second ? ["asinh(", "acosh(", "atanh("] : ["sinh(", "cosh(", "tanh("]

        var list: [GridKey] = []

        // 第 1 行
        list += [
            GridKey(key: .openParen, label: "(", col: 0, row: 0, style: .function),
            GridKey(key: .closeParen, label: ")", col: 1, row: 0, style: .function),
            GridKey(key: .memoryClear, label: "mc", col: 2, row: 0, style: .function),
            GridKey(key: .memoryAdd, label: "m+", col: 3, row: 0, style: .function),
            GridKey(key: .memorySubtract, label: "m−", col: 4, row: 0, style: .function),
            GridKey(key: .memoryRecall, label: "mr", col: 5, row: 0, style: .function),
            GridKey(key: .backspace, label: "⌫", col: 6, row: 0, style: .function),
            GridKey(key: .clear, label: "AC", col: 7, row: 0, style: .function),
            GridKey(key: .percent, label: "%", col: 8, row: 0, style: .function),
            GridKey(key: .divide, label: "÷", col: 9, row: 0, style: .accent)
        ]

        // 第 2 行
        list += [
            GridKey(key: .second, label: "2ⁿᵈ", col: 0, row: 1, style: .function, isActive: second),
            GridKey(key: .insert("²"), label: "x²", col: 1, row: 1, style: .function),
            GridKey(key: .insert("³"), label: "x³", col: 2, row: 1, style: .function),
            GridKey(key: .insert("^"), label: "xʸ", col: 3, row: 1, style: .function),
            GridKey(key: .insert("e^"), label: "eˣ", col: 4, row: 1, style: .function),
            GridKey(key: .insert("10^"), label: "10ˣ", col: 5, row: 1, style: .function),
            GridKey(key: .digit("7"), label: "7", col: 6, row: 1),
            GridKey(key: .digit("8"), label: "8", col: 7, row: 1),
            GridKey(key: .digit("9"), label: "9", col: 8, row: 1),
            GridKey(key: .multiply, label: "×", col: 9, row: 1, style: .accent)
        ]

        // 第 3 行
        list += [
            GridKey(key: .insert("⁻¹"), label: "1/x", col: 0, row: 2, style: .function),
            GridKey(key: .insert("√("), label: "²√x", col: 1, row: 2, style: .function),
            GridKey(key: .insert("∛("), label: "³√x", col: 2, row: 2, style: .function),
            GridKey(key: .insert("ʸ√"), label: "ʸ√", col: 3, row: 2, style: .function),
            GridKey(key: .insert("ln("), label: "ln", col: 4, row: 2, style: .function),
            GridKey(key: .insert("log("), label: "log₁₀", col: 5, row: 2, style: .function),
            GridKey(key: .digit("4"), label: "4", col: 6, row: 2),
            GridKey(key: .digit("5"), label: "5", col: 7, row: 2),
            GridKey(key: .digit("6"), label: "6", col: 8, row: 2),
            GridKey(key: .subtract, label: "−", col: 9, row: 2, style: .accent)
        ]

        // 第 4 行
        list += [
            GridKey(key: .insert("!"), label: "x!", col: 0, row: 3, style: .function),
            GridKey(key: .insert(trigInsert[0]), label: trig[0], col: 1, row: 3, style: .function),
            GridKey(key: .insert(trigInsert[1]), label: trig[1], col: 2, row: 3, style: .function),
            GridKey(key: .insert(trigInsert[2]), label: trig[2], col: 3, row: 3, style: .function),
            GridKey(key: .insert("e"), label: "e", col: 4, row: 3, style: .function),
            GridKey(key: .insert("E"), label: "EE", col: 5, row: 3, style: .function),
            GridKey(key: .digit("1"), label: "1", col: 6, row: 3),
            GridKey(key: .digit("2"), label: "2", col: 7, row: 3),
            GridKey(key: .digit("3"), label: "3", col: 8, row: 3),
            GridKey(key: .add, label: "+", col: 9, row: 3, style: .accent)
        ]

        // 第 5 行
        list += [
            GridKey(key: .random, label: "Rand", col: 0, row: 4, style: .function),
            GridKey(key: .insert(hypoInsert[0]), label: hypo[0], col: 1, row: 4, style: .function),
            GridKey(key: .insert(hypoInsert[1]), label: hypo[1], col: 2, row: 4, style: .function),
            GridKey(key: .insert(hypoInsert[2]), label: hypo[2], col: 3, row: 4, style: .function),
            GridKey(key: .insert("π"), label: "π", col: 4, row: 4, style: .function),
            GridKey(key: .toggleAngle, label: model.radians ? "Rad" : "Deg", col: 5, row: 4, style: .function),
            GridKey(key: .sign, label: "+/−", col: 6, row: 4, style: .function),
            GridKey(key: .digit("0"), label: "0", col: 7, row: 4),
            GridKey(key: .dot, label: ".", col: 8, row: 4),
            GridKey(key: .equals, label: "=", col: 9, row: 4, style: .accent)
        ]

        return list
    }
}
