import SwiftUI

enum KeyStyle {
    case digit
    case accent
    case function
}

struct GridKey: Identifiable {
    let key: CalcKey
    let label: String
    let col: Int
    let row: Int
    var colSpan: Int = 1
    var rowSpan: Int = 1
    var style: KeyStyle = .digit
    var isActive: Bool = false

    var id: String { "\(row)-\(col)" }
}

struct CalcKeyButton: View {
    let label: String
    let style: KeyStyle
    let theme: CalcTheme
    let cornerRadius: CGFloat
    let fontSize: CGFloat
    let isActive: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: fontSize, weight: style == .digit ? .medium : .semibold))
                .foregroundColor(textColor)
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(keyBackground)
                .contentShape(Rectangle())
        }
        .buttonStyle(KeyPressStyle())
    }

    /// 按键背景：液玻璃主题下所有按键都用透明液玻璃，其余用纯色
    @ViewBuilder
    private var keyBackground: some View {
        if useGlass {
            glassKeyShape
        } else {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(background)
        }
    }

    private var useGlass: Bool {
        theme.glassDigitKeys && !isActive
    }

    /// 透明液玻璃：iOS 26+ 用原生 Liquid Glass；更低系统回退半透明毛玻璃，视觉接近
    @ViewBuilder
    private var glassKeyShape: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        if #available(iOS 26.0, *) {
            Color.clear
                .glassEffect(.regular, in: shape)
        } else {
            shape
                .fill(.ultraThinMaterial)
                .overlay(shape.fill(Color.white.opacity(0.25)))
        }
    }

    private var background: Color {
        if isActive { return theme.accentKey }
        switch style {
        case .digit: return theme.digitKey
        case .accent: return theme.accentKey
        case .function: return theme.functionKey
        }
    }

    private var textColor: Color {
        if useGlass { return theme.digitText }
        if isActive { return theme.accentText }
        switch style {
        case .digit: return theme.digitText
        case .accent: return theme.accentText
        case .function: return theme.functionText
        }
    }
}

struct KeyPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.55 : 1.0)
    }
}

struct KeypadGrid: View {
    let columns: Int
    let rows: Int
    let gap: CGFloat
    let cornerRadius: CGFloat
    let keys: [GridKey]
    let theme: CalcTheme
    let onTap: (CalcKey) -> Void

    var body: some View {
        GeometryReader { geo in
            let cellW = max(1, (geo.size.width - gap * CGFloat(columns - 1)) / CGFloat(columns))
            let cellH = max(1, (geo.size.height - gap * CGFloat(rows - 1)) / CGFloat(rows))
            ZStack(alignment: .topLeading) {
                ForEach(keys) { item in
                    let w = cellW * CGFloat(item.colSpan) + gap * CGFloat(item.colSpan - 1)
                    let h = cellH * CGFloat(item.rowSpan) + gap * CGFloat(item.rowSpan - 1)
                    CalcKeyButton(label: item.label,
                                  style: item.style,
                                  theme: theme,
                                  cornerRadius: cornerRadius,
                                  fontSize: fontSize(width: w, height: h, label: item.label),
                                  isActive: item.isActive) {
                        onTap(item.key)
                    }
                    .frame(width: w, height: h)
                    .offset(x: CGFloat(item.col) * (cellW + gap),
                            y: CGFloat(item.row) * (cellH + gap))
                }
            }
        }
    }

    private func fontSize(width: CGFloat, height: CGFloat, label: String) -> CGFloat {
        let base = min(width, height) * 0.4
        let count = label.count
        var size = base
        if count >= 3 { size = base * 0.66 }
        if count >= 4 { size = base * 0.55 }
        if count >= 5 { size = base * 0.48 }
        return max(9, size)
    }
}
