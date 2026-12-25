import SwiftUI
import Combine

final class SettingsStore: ObservableObject {
    @Published var themeID: String {
        didSet { UserDefaults.standard.set(themeID, forKey: "duocalc.themeID") }
    }
    @Published var soundID: String {
        didSet {
            UserDefaults.standard.set(soundID, forKey: "duocalc.soundID")
            // 钢琴音阶与搞笑语音互斥：选音阶时自动关闭搞笑
            if soundID == SoundPack.scale.id && funSoundEnabled {
                funSoundEnabled = false
            }
        }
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
    @Published var funSoundEnabled: Bool {
        didSet {
            UserDefaults.standard.set(funSoundEnabled, forKey: "duocalc.funSoundEnabled")
            // 打开搞笑时自动关掉钢琴音阶，回落到默认水滴
            if funSoundEnabled && soundID == SoundPack.scale.id {
                soundID = SoundPack.drop.id
            }
        }
    }
    @Published var funSoundMode: String {
        didSet { UserDefaults.standard.set(funSoundMode, forKey: "duocalc.funSoundMode") }
    }
    @Published var funSoundIndex: Int {
        didSet { UserDefaults.standard.set(funSoundIndex, forKey: "duocalc.funSoundIndex") }
    }
    @Published var scaleTimbreID: String {
        didSet { UserDefaults.standard.set(scaleTimbreID, forKey: "duocalc.scaleTimbreID") }
    }
    @Published var scaleOctaveID: String {
        didSet { UserDefaults.standard.set(scaleOctaveID, forKey: "duocalc.scaleOctaveID") }
    }
    @Published var scaleSustain: Bool {
        didSet { UserDefaults.standard.set(scaleSustain, forKey: "duocalc.scaleSustain") }
    }

    init() {
        let d = UserDefaults.standard
        d.register(defaults: [
            "duocalc.themeID": "aurora",
            "duocalc.soundID": "drop",
            "duocalc.haptics": true,
            "duocalc.fontLevel": 2,
            "duocalc.decimals": 6,
            "duocalc.funSoundEnabled": false,
            "duocalc.funSoundMode": FunSoundMode.random.rawValue,
            "duocalc.funSoundIndex": 1,
            "duocalc.scaleTimbreID": ScaleTimbre.piano.rawValue,
            "duocalc.scaleOctaveID": ScaleOctave.mid.rawValue,
            "duocalc.scaleSustain": false
        ])
        let storedTheme = d.string(forKey: "duocalc.themeID") ?? "aurora"
        // 旧版本主题已删除时回落到默认主题
        themeID = CalcTheme.all.contains(where: { $0.id == storedTheme }) ? storedTheme : "aurora"
        let storedSound = d.string(forKey: "duocalc.soundID") ?? "drop"
        soundID = (storedSound == "voice") ? "drop" : storedSound
        hapticsEnabled = d.bool(forKey: "duocalc.haptics")
        fontLevel = min(max(d.integer(forKey: "duocalc.fontLevel"), 0), 4)
        decimals = min(max(d.integer(forKey: "duocalc.decimals"), 0), 8)
        funSoundEnabled = d.bool(forKey: "duocalc.funSoundEnabled")
        let storedMode = d.string(forKey: "duocalc.funSoundMode") ?? FunSoundMode.random.rawValue
        funSoundMode = FunSoundMode(rawValue: storedMode)?.rawValue ?? FunSoundMode.random.rawValue
        let storedIndex = d.integer(forKey: "duocalc.funSoundIndex")
        funSoundIndex = FunSound.sound(id: storedIndex)?.id ?? 1
        let storedTimbre = d.string(forKey: "duocalc.scaleTimbreID") ?? ScaleTimbre.piano.rawValue
        scaleTimbreID = ScaleTimbre.timbre(id: storedTimbre).rawValue
        let storedOctave = d.string(forKey: "duocalc.scaleOctaveID") ?? ScaleOctave.mid.rawValue
        scaleOctaveID = ScaleOctave.octave(id: storedOctave).rawValue
        scaleSustain = d.bool(forKey: "duocalc.scaleSustain")
        // 初始化期间 didSet 不触发，兜底保证两者不同时开启
        if soundID == SoundPack.scale.id && funSoundEnabled {
            soundID = SoundPack.drop.id
        }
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

    var scaleTimbre: ScaleTimbre {
        ScaleTimbre.timbre(id: scaleTimbreID)
    }

    var scaleOctave: ScaleOctave {
        ScaleOctave.octave(id: scaleOctaveID)
    }

    /// 字体大小 5 档对应的缩放系数（作用于显示数字与历史列表，不影响键帽）。
    var fontScale: CGFloat {
        let levels: [CGFloat] = [0.86, 0.93, 1.0, 1.10, 1.24]
        return levels[min(max(fontLevel, 0), 4)]
    }
}
