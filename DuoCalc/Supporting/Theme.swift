import SwiftUI

struct CalcTheme: Identifiable, Equatable {
    let id: String
    let name: String
    let isLight: Bool
    let background: Color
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

    static let all: [CalcTheme] = [
        CalcTheme(id: "midnightGreen", name: "午夜绿", isLight: false,
                  background: "#131315", digitKey: "#D8D8DC", accentKey: "#3ED9A4", functionKey: "#3A3A3C",
                  digitText: "#1C1C1E", accentText: "#06231A", functionText: "#F2F2F7",
                  displayText: "#FFFFFF", historyText: "#9A9AA0",
                  iconBackground: "#2A2A2E", separator: "#2C2C30"),
        CalcTheme(id: "morningWhite", name: "晨白", isLight: true,
                  background: "#F7F7F9", digitKey: "#FFFFFF", accentKey: "#3B82F6", functionKey: "#E8E8ED",
                  digitText: "#1C1C1E", accentText: "#FFFFFF", functionText: "#3A3A3C",
                  displayText: "#1C1C1E", historyText: "#8E8E93",
                  iconBackground: "#E8E8ED", separator: "#E2E2E7"),
        CalcTheme(id: "warmSand", name: "暖砂", isLight: false,
                  background: "#1B1613", digitKey: "#E5DFD6", accentKey: "#F59E0B", functionKey: "#3B322B",
                  digitText: "#2A2118", accentText: "#2B1A00", functionText: "#F5EFE6",
                  displayText: "#FFF7EC", historyText: "#A69684",
                  iconBackground: "#322A24", separator: "#33291F"),
        CalcTheme(id: "cinnabar", name: "朱砂", isLight: false,
                  background: "#170F0F", digitKey: "#EDE4E0", accentKey: "#E5484D", functionKey: "#3A2B2B",
                  digitText: "#27171A", accentText: "#FFF2F0", functionText: "#F3E6E3",
                  displayText: "#FFF5F2", historyText: "#A88C88",
                  iconBackground: "#332525", separator: "#332222"),
        CalcTheme(id: "sakura", name: "樱粉", isLight: true,
                  background: "#FFF4F6", digitKey: "#FFFFFF", accentKey: "#F472B6", functionKey: "#F6E2E9",
                  digitText: "#3D1F2B", accentText: "#FFFFFF", functionText: "#6B3A4E",
                  displayText: "#3D1F2B", historyText: "#A9808F",
                  iconBackground: "#F6E2E9", separator: "#F0DDE4"),
        CalcTheme(id: "mistBlue", name: "雾蓝", isLight: false,
                  background: "#101722", digitKey: "#D6E0EC", accentKey: "#60A5FA", functionKey: "#26303F",
                  digitText: "#132030", accentText: "#0B1B33", functionText: "#DCE6F2",
                  displayText: "#EAF2FF", historyText: "#7F90A6",
                  iconBackground: "#1F2A3A", separator: "#1E2836"),
        CalcTheme(id: "graphite", name: "石墨", isLight: false,
                  background: "#1C1C1E", digitKey: "#3A3A3C", accentKey: "#8E8E93", functionKey: "#2C2C2E",
                  digitText: "#FFFFFF", accentText: "#FFFFFF", functionText: "#EBEBF0",
                  displayText: "#FFFFFF", historyText: "#8E8E93",
                  iconBackground: "#2C2C2E", separator: "#2C2C2E"),
        CalcTheme(id: "moss", name: "苔藓", isLight: false,
                  background: "#12160F", digitKey: "#DDE3D3", accentKey: "#A3B86C", functionKey: "#2B3225",
                  digitText: "#1C2217", accentText: "#1A220D", functionText: "#E7EDDD",
                  displayText: "#F2F7E9", historyText: "#8E9A7E",
                  iconBackground: "#242B1E", separator: "#232A1D"),
        CalcTheme(id: "violetNight", name: "紫夜", isLight: false,
                  background: "#15111F", digitKey: "#E4DFF0", accentKey: "#A78BFA", functionKey: "#2C2640",
                  digitText: "#1E1830", accentText: "#150D33", functionText: "#E9E3F7",
                  displayText: "#F3EEFF", historyText: "#8B80A6",
                  iconBackground: "#241D36", separator: "#241D33"),
        CalcTheme(id: "cream", name: "奶油", isLight: true,
                  background: "#FFFBF0", digitKey: "#FFFFFF", accentKey: "#FBBF24", functionKey: "#F4EBD5",
                  digitText: "#3B2F14", accentText: "#3B2A06", functionText: "#5C4A22",
                  displayText: "#3B2F14", historyText: "#A09272",
                  iconBackground: "#F4EBD5", separator: "#EFE4CB"),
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
                  iconBackground: "#F6E3B4", separator: "#F1DFB2")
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
}
