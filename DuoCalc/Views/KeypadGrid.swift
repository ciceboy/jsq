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
            ZStack {
                capBackground
                Text(label)
                    .font(.system(size: fontSize, weight: style == .digit ? .medium : .semibold))
                    .foregroundColor(textColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(KeyPressStyle(cornerRadius: cornerRadius,
                                   baseColor: baseColor,
                                   isGlass: useGlass))
    }

    /// 键帽表层：液玻璃主题保留原生玻璃，其余用「上亮下暗」渐变 + 顶部内高光边
    @ViewBuilder
    private var capBackground: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        if useGlass {
            glassKeyShape
        } else {
            shape
                .fill(LinearGradient(colors: [capTop, capBottom],
                                     startPoint: .top, endPoint: .bottom))
                .overlay(
                    shape.strokeBorder(Color.white.opacity(theme.isLight ? 0.8 : 0.22), lineWidth: 1)
                )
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

    /// 键帽渐变顶部（提亮）、底部（浅色主题保持原色，深色主题略压暗）
    private var capTop: Color {
        background.blended(with: .white, amount: theme.isLight ? 0.45 : 0.16)
    }

    private var capBottom: Color {
        theme.isLight ? background : background.blended(with: .black, amount: 0.08)
    }

    /// 键帽厚度底座（暗部）——由主题色自动派生，所有主题统一生效
    private var baseColor: Color {
        if useGlass {
            return Color(red: 0.47, green: 0.55, blue: 0.67, opacity: 0.35)
        }
        return background.blended(with: .black, amount: theme.isLight ? 0.24 : 0.48)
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

/// 立体按键：底部厚度边 + 投影，按下时键帽下沉、厚度收窄、阴影收紧
struct KeyPressStyle: ButtonStyle {
    let cornerRadius: CGFloat
    let baseColor: Color
    let isGlass: Bool

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        return ZStack {
            shape
                .fill(baseColor)
                .offset(y: pressed ? 1 : (isGlass ? 3 : 4))
                .shadow(color: .black.opacity(pressed ? 0.10 : (isGlass ? 0.16 : 0.22)),
                        radius: pressed ? 2 : (isGlass ? 8 : 6),
                        x: 0, y: pressed ? 1 : (isGlass ? 6 : 5))
            configuration.label
                .offset(y: pressed ? 3 : 0)
                .brightness(pressed ? -0.05 : 0)
        }
        .animation(.easeOut(duration: 0.08), value: pressed)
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
