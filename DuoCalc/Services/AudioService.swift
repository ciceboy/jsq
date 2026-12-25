import AVFoundation
import Foundation

final class AudioService {
    static let shared = AudioService()

    /// 所有音效统一走 AVAudioPlayer 轮转预热池，由音量滑块统一控制。
    /// 强引用长期持有，保留防野指针崩溃的修复。
    private var pools: [String: [AVAudioPlayer]] = [:]
    private var cursors: [String: Int] = [:]
    private var currentPlayer: AVAudioPlayer?
    private let poolSize = 4

    /// 音效音量（0...1），由 SettingsStore 同步；对按键音、钢琴音阶、搞笑语音统一生效
    var soundVolume: Float = 1.0
    /// 文件路径缓存，避免每次按键都做 Bundle 查找
    private var soundURLs: [String: URL] = [:]

    /// 所有音频调用都在专用串行后台队列上执行，不占用主线程
    private let audioQueue = DispatchQueue(label: "duocalc.audio", qos: .userInteractive)

    private init() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, options: [.mixWithOthers])
        try? session.setActive(true)
    }

    /// 普通按键音。packID == "off" 时不播放。
    func play(packID: String, isDigit: Bool) {
        if packID == "off" { return }
        let name = packID + (isDigit ? "_d" : "_o")
        audioQueue.async { [weak self] in
            self?.playViaPlayer(name)
        }
    }

    /// 音阶演奏键位 → 基准音符名（nil 表示静音：退格、−、+、= 及所有功能/科学键）。
    /// 真实钢琴音阶（Salamander Grand Piano / Yamaha C5 实录，整体下移纯四度），
    /// 按低音 sol → sol′ 连续上行排布：
    /// ( ) D4 · 0 E4 · . F#4 · 1 G4 … 7 F#5 · 8 G5 · 9 A5 · C B5 · ÷ C6 · × D6
    static func scaleNote(for key: CalcKey) -> String? {
        switch key {
        case .openParen, .closeParen: return "g3"
        case .digit("0"): return "a3"
        case .dot: return "b3"
        case .digit("1"): return "c4"
        case .digit("2"): return "d4"
        case .digit("3"): return "e4"
        case .digit("4"): return "f4"
        case .digit("5"): return "g4"
        case .digit("6"): return "a4"
        case .digit("7"): return "b4"
        case .digit("8"): return "c5"
        case .digit("9"): return "d5"
        case .clear: return "e5"
        case .divide: return "f5"
        case .multiply: return "g5"
        default: return nil
        }
    }

    /// 固定音源：真实钢琴（Salamander Grand Piano / Yamaha C5）+ 中音区 + 延音踏板
    static func scaleFileName(note: String) -> String {
        "scale_celesta_mid_\(note)_sus"
    }

    /// 音阶演奏按键音：与搞笑语音同一 AVAudioPlayer 通道，允许音符自然叠音延音。
    func playScale(key: CalcKey) {
        guard let note = Self.scaleNote(for: key) else { return }
        let name = Self.scaleFileName(note: note)
        audioQueue.async { [weak self] in
            self?.playViaPlayer(name, stopOthers: false)
        }
    }

    /// 设置页试听：播放一小段上行音阶（do re mi fa sol）。
    func playScaleDemo() {
        let notes = ["c4", "d4", "e4", "f4", "g4"]
        for (i, note) in notes.enumerated() {
            let name = Self.scaleFileName(note: note)
            audioQueue.asyncAfter(deadline: .now() + Double(i) * 0.16) { [weak self] in
                self?.playViaPlayer(name, stopOthers: false)
            }
        }
    }

    /// 播放一条搞笑语音。
    func playFun(_ sound: FunSound) {
        audioQueue.async { [weak self] in
            self?.playViaPlayer(sound.file)
        }
    }

    func playFunRandom() {
        guard let sound = FunSound.all.randomElement() else { return }
        playFun(sound)
    }

    private func cachedURL(_ name: String) -> URL? {
        if let u = soundURLs[name] { return u }
        guard let u = Bundle.main.url(forResource: name, withExtension: "wav") else { return nil }
        soundURLs[name] = u
        return u
    }

    /// 统一播放入口：轮转复用已 prepareToPlay 的实例，应用当前音量。
    /// stopOthers 为 true 时停掉上一次播放（按键音/搞笑语音互斥）；钢琴音阶为 false 允许叠音。
    private func playViaPlayer(_ name: String, stopOthers: Bool = true) {
        guard let url = cachedURL(name) else { return }
        let arr = pool(for: name, url: url)
        guard !arr.isEmpty else { return }

        let idx = cursors[name] ?? 0
        let player = arr[idx % arr.count]
        cursors[name] = (idx + 1) % arr.count

        player.volume = min(max(soundVolume, 0), 1)
        if stopOthers {
            // 同一时刻只响一段：只停掉上一次的播放器
            if let cur = currentPlayer, cur !== player, cur.isPlaying { cur.stop() }
        }
        // 轮转撞上仍在播放的实例时先归零，避免同一实例被重复触发
        if player.isPlaying { player.stop() }
        if player.currentTime > 0 { player.currentTime = 0 }
        if stopOthers { currentPlayer = player }
        player.play()
    }

    private func pool(for name: String, url: URL) -> [AVAudioPlayer] {
        if let existing = pools[name] { return existing }
        var arr: [AVAudioPlayer] = []
        for _ in 0..<poolSize {
            guard let p = try? AVAudioPlayer(contentsOf: url) else { break }
            p.delegate = nil
            p.volume = min(max(soundVolume, 0), 1)
            p.prepareToPlay()
            arr.append(p)
        }
        pools[name] = arr
        return arr
    }
}
