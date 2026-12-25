import SwiftUI
import UIKit

struct CalcTheme: Identifiable, Equatable {
    let id: String
    let name: String
    let isLight: Bool
    let background: Color
    let backgroundEnd: Color?
    let backgroundImage: String?
    let backgroundImageWide: String?
    let snowEffect: Bool
    let glassDigitKeys: Bool
    let digitKey: Color
    let accentKey: Color
    let functionKey: Color
    let digitText: Color
    let accentText: Color
    let functionText: Color
    let displayText: Color
    let historyText: Color
    let iconBackground: Color
    let separator: Color

    init(id: String,
         name: String,
         isLight: Bool,
         background: String,
         backgroundEnd: String? = nil,
         backgroundImage: String? = nil,
         backgroundImageWide: String? = nil,
         snowEffect: Bool = false,
         glassDigitKeys: Bool = false,
         digitKey: String,
         accentKey: String,
         functionKey: String,
         digitText: String,
         accentText: String,
         functionText: String,
         displayText: String,
         historyText: String,
         iconBackground: String,
         separator: String) {
        self.id = id
        self.name = name
        self.isLight = isLight
        self.background = Color(hex: background)
        self.backgroundEnd = backgroundEnd.map { Color(hex: $0) }
        self.backgroundImage = backgroundImage
        self.backgroundImageWide = backgroundImageWide
        self.snowEffect = snowEffect
        self.glassDigitKeys = glassDigitKeys
        self.digitKey = Color(hex: digitKey)
        self.accentKey = Color(hex: accentKey)
        self.functionKey = Color(hex: functionKey)
        self.digitText = Color(hex: digitText)
        self.accentText = Color(hex: accentText)
        self.functionText = Color(hex: functionText)
        self.displayText = Color(hex: displayText)
        self.historyText = Color(hex: historyText)
        self.iconBackground = Color(hex: iconBackground)
        self.separator = Color(hex: separator)
    }

    /// 全屏背景：设置了渐变终止色时使用渐变，否则纯色
    var backgroundStyle: AnyShapeStyle {
        if let end = backgroundEnd {
            return AnyShapeStyle(LinearGradient(colors: [background, end],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing))
        }
        return AnyShapeStyle(background)
    }

    /// 可作为视图背景使用（支持 ignoresSafeArea）。
    /// 设置页等不知道展开状态的场景用竖版图；主界面用 ThemeBackgroundView 按展开状态选图。
    @ViewBuilder
    var backgroundView: some View {
        if let img = backgroundImage ?? backgroundImageWide {
            Image(img).resizable().scaledToFill()
        } else if let end = backgroundEnd {
            LinearGradient(colors: [background, end],
                           startPoint: .topLeading,
                           endPoint: .bottomTrailing)
        } else {
            background
        }
    }

    static let all: [CalcTheme] = [
        CalcTheme(id: "aurora", name: "极光", isLight: false,
                  background: "#0C1824", digitKey: "#17293B", accentKey: "#2FD6B5", functionKey: "#1D3850",
                  digitText: "#E6F7F2", accentText: "#04231C", functionText: "#9FD5C9",
                  displayText: "#E9FFF9", historyText: "#7FB8AC",
                  iconBackground: "#1D3850", separator: "#081119"),
        CalcTheme(id: "cyberNeon", name: "赛博霓虹", isLight: false,
                  background: "#0B0B12", digitKey: "#1A1A2C", accentKey: "#FF3D8B", functionKey: "#26263D",
                  digitText: "#EAF6FF", accentText: "#FFFFFF", functionText: "#9A9AC8",
                  displayText: "#7CF7FF", historyText: "#6F7DA8",
                  iconBackground: "#26263D", separator: "#05050A"),
        CalcTheme(id: "retroPrint", name: "复古印刷", isLight: true,
                  background: "#F2E8D5", digitKey: "#FFFBF0", accentKey: "#D6482F", functionKey: "#E7D9BE",
                  digitText: "#2B241B", accentText: "#FFF7EA", functionText: "#6B5C45",
                  displayText: "#2B241B", historyText: "#8C7A5E",
                  iconBackground: "#E7D9BE", separator: "#E2D4BB"),
        CalcTheme(id: "matchaLatte", name: "抹茶拿铁", isLight: true,
                  background: "#E9F1DF", digitKey: "#FFFFFF", accentKey: "#7BA55C", functionKey: "#D7E5C6",
                  digitText: "#2E3A24", accentText: "#FFFFFF", functionText: "#566848",
                  displayText: "#2E3A24", historyText: "#7B8F69",
                  iconBackground: "#D7E5C6", separator: "#D5E2C5"),
        CalcTheme(id: "sunset", name: "落日熔金", isLight: true,
                  background: "#FF9A6C", backgroundEnd: "#FFC67D",
                  digitKey: "#FFF6EC", accentKey: "#FF6B4A", functionKey: "#FFE3C8",
                  digitText: "#4A2415", accentText: "#FFF6EC", functionText: "#8A4A2C",
                  displayText: "#3D1D10", historyText: "#7A3D22",
                  iconBackground: "#FFE3C8", separator: "#F08A5E"),
        CalcTheme(id: "oceanSoda", name: "海盐苏打", isLight: true,
                  background: "#E6F4F8", digitKey: "#FFFFFF", accentKey: "#2CA8C9", functionKey: "#CDE9F0",
                  digitText: "#103A46", accentText: "#FFFFFF", functionText: "#3F6E7C",
                  displayText: "#103A46", historyText: "#5F8C99",
                  iconBackground: "#CDE9F0", separator: "#D0E8EF"),

        CalcTheme(id: "driedRose", name: "干枯玫瑰", isLight: true,
                  background: "#EAD9D5", digitKey: "#F7EFEC", accentKey: "#C79A96", functionKey: "#DDC7C2",
                  digitText: "#4A3330", accentText: "#3E2825", functionText: "#6B504C",
                  displayText: "#4A3330", historyText: "#8E726D",
                  iconBackground: "#DDC7C2", separator: "#D9C5C0"),
        CalcTheme(id: "hazeBlue", name: "雾霭蓝", isLight: true,
                  background: "#DCE4E6", digitKey: "#F1F5F6", accentKey: "#8FA9B4", functionKey: "#C8D5DA",
                  digitText: "#2E3F47", accentText: "#23333A", functionText: "#55707B",
                  displayText: "#2E3F47", historyText: "#718A93",
                  iconBackground: "#C8D5DA", separator: "#CAD8DD"),
        CalcTheme(id: "sage", name: "鼠尾草", isLight: true,
                  background: "#E0E4D8", digitKey: "#F3F5ED", accentKey: "#9DAF8F", functionKey: "#CFD6C4",
                  digitText: "#39422F", accentText: "#2E3826", functionText: "#5F6F54",
                  displayText: "#39422F", historyText: "#7F8B72",
                  iconBackground: "#CFD6C4", separator: "#CFD6C3"),
        CalcTheme(id: "ashLavender", name: "灰薰衣草", isLight: true,
                  background: "#E3DDE7", digitKey: "#F5F1F8", accentKey: "#A996B8", functionKey: "#D4CBDD",
                  digitText: "#3D3347", accentText: "#32283C", functionText: "#66597A",
                  displayText: "#3D3347", historyText: "#857690",
                  iconBackground: "#D4CBDD", separator: "#D3C8DC"),
        CalcTheme(id: "oatLatte", name: "燕麦奶咖", isLight: true,
                  background: "#EAE0D2", digitKey: "#F8F2E7", accentKey: "#C1A88B", functionKey: "#DDD0BC",
                  digitText: "#463A2B", accentText: "#3A2F22", functionText: "#76644F",
                  displayText: "#463A2B", historyText: "#937F66",
                  iconBackground: "#DDD0BC", separator: "#D9C9B3"),
        CalcTheme(id: "duskCharcoal", name: "暮色炭灰", isLight: false,
                  background: "#30353A", digitKey: "#3E444A", accentKey: "#93A1A8", functionKey: "#373D42",
                  digitText: "#E8EDEF", accentText: "#1A1F22", functionText: "#A9B5BB",
                  displayText: "#EDF2F4", historyText: "#7E8C93",
                  iconBackground: "#373D42", separator: "#262B2F"),

        CalcTheme(id: "moonLuna", name: "月光露娜", isLight: true,
                  background: "#FDF2FA", digitKey: "#FFFFFF", accentKey: "#F0649E", functionKey: "#F7E1F1",
                  digitText: "#43264D", accentText: "#FFFFFF", functionText: "#7A4A8A",
                  displayText: "#3B1F4D", historyText: "#8E6A9E",
                  iconBackground: "#F2DCEB", separator: "#F0DCEC"),
        CalcTheme(id: "kuromiNight", name: "库洛米暗夜", isLight: false,
                  background: "#160F1E", digitKey: "#F2E6F5", accentKey: "#FF4FA3", functionKey: "#33243F",
                  digitText: "#2A1633", accentText: "#2A0A1E", functionText: "#F3E6FA",
                  displayText: "#FFF2FC", historyText: "#9A7FAE",
                  iconBackground: "#281B35", separator: "#2E203B"),
        CalcTheme(id: "peachBunny", name: "蜜桃兔兔", isLight: true,
                  background: "#FFF6F2", digitKey: "#FFFFFF", accentKey: "#F57863", functionKey: "#FFE6DC",
                  digitText: "#4A2A22", accentText: "#FFFFFF", functionText: "#8A4E40",
                  displayText: "#3D211A", historyText: "#A8806F",
                  iconBackground: "#FFE3D8", separator: "#F7DED4"),
        CalcTheme(id: "totoroForest", name: "龙猫森林", isLight: true,
                  background: "#F1F6E8", digitKey: "#FFFFFF", accentKey: "#4E9A66", functionKey: "#DFEBD2",
                  digitText: "#2E4028", accentText: "#FFFFFF", functionText: "#4C6640",
                  displayText: "#2B3A24", historyText: "#7C8F6E",
                  iconBackground: "#DFEBD2", separator: "#DCE8D0"),
        CalcTheme(id: "lavenderWish", name: "香芋星愿", isLight: true,
                  background: "#F7F2FF", digitKey: "#FFFFFF", accentKey: "#8F6FF0", functionKey: "#EAE0FF",
                  digitText: "#35255C", accentText: "#FFFFFF", functionText: "#5D4590",
                  displayText: "#2F1F55", historyText: "#8D79BA",
                  iconBackground: "#E6DAFF", separator: "#E5DAFA"),
        CalcTheme(id: "honeyBear", name: "蜂蜜小熊", isLight: true,
                  background: "#FFF8E3", digitKey: "#FFFFFF", accentKey: "#F2A93B", functionKey: "#F9E8BE",
                  digitText: "#4B3415", accentText: "#3B2606", functionText: "#7A5A22",
                  displayText: "#3E2B0F", historyText: "#A38C5A",
                  iconBackground: "#F6E3B4", separator: "#F1DFB2"),

        CalcTheme(id: "christmas", name: "圣诞雪夜", isLight: true,
                  background: "#F2E7EE", backgroundImage: "XmasBG_Tall", backgroundImageWide: "XmasBG_Wide",
                  snowEffect: true, glassDigitKeys: true,
                  digitKey: "#FFFFFF", accentKey: "#C9931B", functionKey: "#EAF1F8",
                  digitText: "#24344D", accentText: "#FFFFFF", functionText: "#4A6180",
                  displayText: "#1F2F49", historyText: "#5D7292",
                  iconBackground: "#EAF1F8", separator: "#DFE8F2")
    ]

    static func theme(id: String) -> CalcTheme {
        all.first { $0.id == id } ?? all[0]
    }
}

extension Color {
    init(hex: String) {
        var s = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        if s.count == 6 { s += "FF" }
        var v: UInt64 = 0
        Scanner(string: s).scanHexInt64(&v)
        self.init(.sRGB,
                  red: Double((v >> 24) & 0xFF) / 255.0,
                  green: Double((v >> 16) & 0xFF) / 255.0,
                  blue: Double((v >> 8) & 0xFF) / 255.0,
                  opacity: Double(v & 0xFF) / 255.0)
    }

    /// 与另一颜色按比例混合，用于从主题色派生按键高光/暗部/厚度边
    func blended(with other: Color, amount: CGFloat) -> Color {
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        guard UIColor(self).getRed(&r1, green: &g1, blue: &b1, alpha: &a1),
              UIColor(other).getRed(&r2, green: &g2, blue: &b2, alpha: &a2) else { return self }
        let t = min(max(amount, 0), 1)
        return Color(red: Double(r1 + (r2 - r1) * t),
                     green: Double(g1 + (g2 - g1) * t),
                     blue: Double(b1 + (b2 - b1) * t),
                     opacity: Double(a1 + (a2 - a1) * t))
    }

    /// 相对亮度（0~1），用于按按键自身颜色派生高光/暗部/描边
    var luminance: CGFloat {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        guard UIColor(self).getRed(&r, green: &g, blue: &b, alpha: &a) else { return 0.5 }
        return 0.2126 * r + 0.7152 * g + 0.0722 * b
    }
}

/// 主界面背景：折叠态/直板屏用竖版图，展开态（宽幅）用横版图；无图主题回退渐变或纯色
struct ThemeBackgroundView: View {
    let theme: CalcTheme
    var unfolded: Bool = false

    var body: some View {
        if let name = unfolded ? (theme.backgroundImageWide ?? theme.backgroundImage)
                               : (theme.backgroundImage ?? theme.backgroundImageWide) {
            Image(name).resizable().scaledToFill()
        } else {
            theme.backgroundView
        }
    }
}
