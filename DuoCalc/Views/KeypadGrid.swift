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
                    .shadow(color: textShadowColor, radius: 0.6, x: 0, y: 1)
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(KeyPressStyle(cornerRadius: cornerRadius,
                                   baseColor: lipColor,
                                   borderColor: borderColor,
                                   isGlass: useGlass,
                                   isLightKey: isLightKey))
    }

    /// 键帽表层：液玻璃主题保留原生玻璃，其余为重拟物——深色描边 + 三段凸起渐变
    /// + 顶部半月高光 + 内高光/内阴影
    @ViewBuilder
    private var capBackground: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        if useGlass {
            glassKeyShape
        } else {
            ZStack {
                shape
                    .fill(LinearGradient(colors: [capTop, capMid, capBottom],
                                         startPoint: .top, endPoint: .bottom))
                // 顶部半月形反光（重拟物最关键的质感）
                GeometryReader { g in
                    Ellipse()
                        .fill(LinearGradient(colors: [Color.white.opacity(glossOpacity),
                                                      Color.white.opacity(0)],
                                             startPoint: .top, endPoint: .bottom))
                        .frame(width: g.size.width * 0.86, height: g.size.height * 0.40)
                        .position(x: g.size.width / 2, y: g.size.height * 0.23)
                }
                // 顶部内高光边 + 底部内阴影（裁切在键帽内，形成内凹质感）
                shape.strokeBorder(Color.white.opacity(innerHighlight), lineWidth: 2)
                    .blur(radius: 0.8)
                    .offset(y: 1)
                shape.strokeBorder(Color.black.opacity(innerShadow), lineWidth: 4)
                    .blur(radius: 1.8)
                    .offset(y: -2)
            }
            .clipShape(shape)
            .overlay(shape.strokeBorder(borderColor, lineWidth: 1.5))
        }
    }

    private var useGlass: Bool {
        theme.glassDigitKeys && !isActive
    }

    /// 透明液玻璃：iOS 26+ 用原生 Liquid Glass；更低系统回退半透明毛玻璃。
    /// 叠加顶部半月高光、内高光/阴影与柔和深色描边，保留通透同时增强立体凸起。
    @ViewBuilder
    private var glassKeyShape: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        ZStack {
            if #available(iOS 26.0, *) {
                Color.clear
                    .glassEffect(.regular, in: shape)
            } else {
                shape
                    .fill(.ultraThinMaterial)
                    .overlay(shape.fill(Color.white.opacity(0.25)))
            }
            // 顶部半月形反光
            GeometryReader { g in
                Ellipse()
                    .fill(LinearGradient(colors: [Color.white.opacity(0.58),
                                                  Color.white.opacity(0)],
                                         startPoint: .top, endPoint: .bottom))
                    .frame(width: g.size.width * 0.84, height: g.size.height * 0.38)
                    .position(x: g.size.width / 2, y: g.size.height * 0.22)
            }
            // 顶部内高光边 + 底部内阴影
            shape.strokeBorder(Color.white.opacity(0.88), lineWidth: 1.8)
                .blur(radius: 0.7)
                .offset(y: 1)
            shape.strokeBorder(Color.black.opacity(0.14), lineWidth: 3)
                .blur(radius: 1.5)
                .offset(y: -1.5)
        }
        .clipShape(shape)
        .overlay(shape.strokeBorder(borderColor.opacity(0.55), lineWidth: 1.3))
    }

    private var background: Color {
        if isActive { return theme.accentKey }
        switch style {
        case .digit: return theme.digitKey
        case .accent: return theme.accentKey
        case .function: return theme.functionKey
        }
    }

    /// 按「按键自身亮度」而非主题明暗派生，兼容深色主题里的浅色键（如库洛米暗夜）
    private var isLightKey: Bool {
        background.luminance > 0.55
    }

    /// 三段凸起渐变：顶部提亮、中段接近原色、底部压暗
    private var capTop: Color {
        background.blended(with: .white, amount: isLightKey ? 0.82 : 0.30)
    }

    private var capMid: Color {
        background.blended(with: .white, amount: isLightKey ? 0.10 : 0.05)
    }

    private var capBottom: Color {
        background.blended(with: .black, amount: isLightKey ? 0.24 : 0.40)
    }

    /// 深色外描边——由主题色派生
    private var borderColor: Color {
        background.blended(with: .black, amount: isLightKey ? 0.58 : 0.75)
    }

    /// 底部厚度边（lip）——由主题色派生
    private var lipColor: Color {
        if useGlass {
            return Color(red: 0.34, green: 0.42, blue: 0.54, opacity: 0.52)
        }
        return background.blended(with: .black, amount: isLightKey ? 0.42 : 0.62)
    }

    private var glossOpacity: CGFloat { isLightKey ? 0.62 : 0.22 }
    private var innerHighlight: CGFloat { isLightKey ? 0.90 : 0.32 }
    private var innerShadow: CGFloat { isLightKey ? 0.22 : 0.45 }

    private var textColor: Color {
        if useGlass { return theme.digitText }
        if isActive { return theme.accentText }
        switch style {
        case .digit: return theme.digitText
        case .accent: return theme.accentText
        case .function: return theme.functionText
        }
    }

    /// 深色字配白色高光阴影，浅色字配轻微深色阴影
    private var textShadowColor: Color {
        if useGlass { return Color.white.opacity(0.55) }
        return resolvedTextColor.luminance > 0.5
            ? Color.black.opacity(0.20)
            : Color.white.opacity(0.45)
    }

    private var resolvedTextColor: Color {
        if isActive { return theme.accentText }
        switch style {
        case .digit: return theme.digitText
        case .accent: return theme.accentText
        case .function: return theme.functionText
        }
    }
}

/// 重拟物按键：厚底边 + 深色外投影 + 外描边，按下时键帽整体下沉、厚度收窄、内阴影加深
struct KeyPressStyle: ButtonStyle {
    let cornerRadius: CGFloat
    let baseColor: Color
    let borderColor: Color
    let isGlass: Bool
    let isLightKey: Bool

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        return ZStack {
            shape
                .fill(baseColor)
                .overlay(shape.strokeBorder(borderColor.opacity(isGlass ? 0.7 : 1.0), lineWidth: 1.5))
                .offset(y: pressed ? 1 : (isGlass ? 5 : 4.5))
                .shadow(color: .black.opacity(pressed ? 0.26
                                              : (isGlass ? 0.34 : (isLightKey ? 0.42 : 0.55))),
                        radius: pressed ? 2 : (isGlass ? 9 : 6),
                        x: 0, y: pressed ? 2 : (isGlass ? 7 : 6))
            configuration.label
                .offset(y: pressed ? (isGlass ? 4 : 3) : 0)
                .brightness(pressed ? -0.08 : 0)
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
