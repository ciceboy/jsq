import SwiftUI
import Combine

final class SettingsStore: ObservableObject {
    @Published var themeID: String {
        didSet { UserDefaults.standard.set(themeID, forKey: "duocalc.themeID") }
    }
    @Published var soundID: String {
        didSet { UserDefaults.standard.set(soundID, forKey: "duocalc.soundID") }
    }
    @Published var hapticsEnabled: Bool {
        didSet { UserDefaults.standard.set(hapticsEnabled, forKey: "duocalc.haptics") }
    }
    @Published var fontLevel: Int {
        didSet { UserDefaults.standard.set(fontLevel, forKey: "duocalc.fontLevel") }
    }
    @Published var decimals: Int {
        didSet { UserDefaults.standard.set(decimals, forKey: "duocalc.decimals") }
    }

    init() {
        let d = UserDefaults.standard
        d.register(defaults: [
            "duocalc.themeID": "midnightGreen",
            "duocalc.soundID": "drop",
            "duocalc.haptics": true,
            "duocalc.fontLevel": 2,
            "duocalc.decimals": 6
        ])
        themeID = d.string(forKey: "duocalc.themeID") ?? "midnightGreen"
        let storedSound = d.string(forKey: "duocalc.soundID") ?? "drop"
        soundID = (storedSound == "voice") ? "drop" : storedSound
        hapticsEnabled = d.bool(forKey: "duocalc.haptics")
        fontLevel = min(max(d.integer(forKey: "duocalc.fontLevel"), 0), 4)
        decimals = min(max(d.integer(forKey: "duocalc.decimals"), 0), 8)
    }

    var theme: CalcTheme {
        CalcTheme.theme(id: themeID)
    }

    var soundPack: SoundPack {
        SoundPack(rawValue: soundID) ?? .drop
    }

    /// 字体大小 5 档对应的缩放系数（作用于显示数字与历史列表，不影响键帽）。
    var fontScale: CGFloat {
        let levels: [CGFloat] = [0.86, 0.93, 1.0, 1.10, 1.24]
        return levels[min(max(fontLevel, 0), 4)]
    }
}
