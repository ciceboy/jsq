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
    @Published var funSoundMode: String {
        didSet { UserDefaults.standard.set(funSoundMode, forKey: "duocalc.funSoundMode") }
    }
    @Published var funSoundIndex: Int {
        didSet { UserDefaults.standard.set(funSoundIndex, forKey: "duocalc.funSoundIndex") }
    }
    @Published var soundVolume: Float {
        didSet {
            let clamped = min(max(soundVolume, 0), 1)
            if clamped != soundVolume { soundVolume = clamped }
            UserDefaults.standard.set(clamped, forKey: "duocalc.soundVolume")
            AudioService.shared.soundVolume = clamped
        }
    }

    init() {
        let d = UserDefaults.standard
        d.register(defaults: [
            "duocalc.themeID": "aurora",
            "duocalc.soundID": "drop",
            "duocalc.haptics": true,
            "duocalc.fontLevel": 2,
            "duocalc.decimals": 6,
            "duocalc.funSoundMode": FunSoundMode.random.rawValue,
            "duocalc.funSoundIndex": 1,
            "duocalc.soundVolume": 1.0
        ])
        let storedTheme = d.string(forKey: "duocalc.themeID") ?? "aurora"
        // 旧版本主题已删除时回落到默认主题
        themeID = CalcTheme.all.contains(where: { $0.id == storedTheme }) ? storedTheme : "aurora"
        let storedSound = d.string(forKey: "duocalc.soundID") ?? "drop"
        // 兼容旧版：旧的 "voice" 或已打开的搞笑语音开关迁移为音效列表中的「搞笑语音」
        let legacyFunEnabled = d.bool(forKey: "duocalc.funSoundEnabled")
        if storedSound == "voice" || (legacyFunEnabled && (storedSound == "drop" || storedSound == "scale")) {
            soundID = SoundPack.fun.id
        } else {
            soundID = SoundPack(rawValue: storedSound) != nil ? storedSound : SoundPack.drop.id
        }
        hapticsEnabled = d.bool(forKey: "duocalc.haptics")
        fontLevel = min(max(d.integer(forKey: "duocalc.fontLevel"), 0), 4)
        decimals = min(max(d.integer(forKey: "duocalc.decimals"), 0), 8)
        let storedMode = d.string(forKey: "duocalc.funSoundMode") ?? FunSoundMode.random.rawValue
        funSoundMode = FunSoundMode(rawValue: storedMode)?.rawValue ?? FunSoundMode.random.rawValue
        let storedIndex = d.integer(forKey: "duocalc.funSoundIndex")
        funSoundIndex = FunSound.sound(id: storedIndex)?.id ?? 1
        soundVolume = min(max(d.float(forKey: "duocalc.soundVolume"), 0), 1)
        AudioService.shared.soundVolume = soundVolume
    }

    var funSoundModeValue: FunSoundMode {
        FunSoundMode(rawValue: funSoundMode) ?? .random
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
