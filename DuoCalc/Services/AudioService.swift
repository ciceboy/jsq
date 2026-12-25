import AudioToolbox
import AVFoundation
import Foundation

final class AudioService {
    static let shared = AudioService()

    /// 按键音：走系统音效服务（AudioServicesPlaySystemSound），延迟接近 0，
    /// 由系统音频服务器直接播放，不受 App 主线程（如雪花动画渲染）繁忙影响。
    private var systemSounds: [String: SystemSoundID] = [:]
    /// 文件路径缓存，避免每次按键都做 Bundle 查找
    private var soundURLs: [String: URL] = [:]

    /// 搞笑语音：AVAudioPlayer 轮转池（需要打断互斥与长音频控制）。
    /// 强引用长期持有，保留防野指针崩溃的修复。
    private var pools: [String: [AVAudioPlayer]] = [:]
    private var cursors: [String: Int] = [:]
    private var currentPlayer: AVAudioPlayer?
    private let poolSize = 4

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
            guard let self else { return }
            if let sid = self.systemSound(for: name) {
                AudioServicesPlaySystemSound(sid)
            } else {
                // 系统音效注册失败时回退到 AVAudioPlayer
                self.playViaPlayer(name)
            }
        }
    }

    /// 音阶演奏键位 → 基准音符名（nil 表示静音：退格、−、+、= 及所有功能/科学键）。
    /// 基准音高按低音 sol → sol′ 连续上行排布，实际音高由所选音区决定：
    /// ( ) G · 0 A · . B · 1 C … 7 B · 8 C′ · 9 D′ · C E′ · ÷ F′ · × G′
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

    /// 按「音色 + 音区 + 音符 + 延音」拼出音源文件名
    static func scaleFileName(note: String,
                              timbre: ScaleTimbre,
                              octave: ScaleOctave,
                              sustain: Bool) -> String {
        "scale_\(timbre.rawValue)_\(octave.rawValue)_\(note)\(sustain ? "_sus" : "")"
    }

    /// 音阶演奏按键音：走同样的低延迟系统音效通道，静音键直接忽略。
    func playScale(key: CalcKey,
                   timbre: ScaleTimbre,
                   octave: ScaleOctave,
                   sustain: Bool) {
        guard let note = Self.scaleNote(for: key) else { return }
        let name = Self.scaleFileName(note: note, timbre: timbre, octave: octave, sustain: sustain)
        audioQueue.async { [weak self] in
            guard let self else { return }
            if let sid = self.systemSound(for: name) {
                AudioServicesPlaySystemSound(sid)
            } else {
                self.playViaPlayer(name)
            }
        }
    }

    /// 设置页试听：按当前音色/音区/延音播放一小段上行音阶（do re mi fa sol）。
    func playScaleDemo(timbre: ScaleTimbre,
                       octave: ScaleOctave,
                       sustain: Bool) {
        let notes = ["c4", "d4", "e4", "f4", "g4"]
        for (i, note) in notes.enumerated() {
            let name = Self.scaleFileName(note: note, timbre: timbre, octave: octave, sustain: sustain)
            audioQueue.asyncAfter(deadline: .now() + Double(i) * 0.16) { [weak self] in
                guard let self else { return }
                if let sid = self.systemSound(for: name) {
                    AudioServicesPlaySystemSound(sid)
                }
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

    /// 懒注册系统音效：首次使用时创建 SystemSoundID，之后直接复用
    private func systemSound(for name: String) -> SystemSoundID? {
        if let id = systemSounds[name] { return id }
        guard let url = cachedURL(name) else { return nil }
        var id: SystemSoundID = 0
        guard AudioServicesCreateSystemSoundID(url as CFURL, &id) == noErr else { return nil }
        systemSounds[name] = id
        return id
    }

    private func cachedURL(_ name: String) -> URL? {
        if let u = soundURLs[name] { return u }
        guard let u = Bundle.main.url(forResource: name, withExtension: "wav") else { return nil }
        soundURLs[name] = u
        return u
    }

    /// AVAudioPlayer 路径（搞笑语音 / 回退）：轮转复用已 prepareToPlay 的实例
    private func playViaPlayer(_ name: String) {
        guard let url = cachedURL(name) else { return }
        let arr = pool(for: name, url: url)
        guard !arr.isEmpty else { return }

        let idx = cursors[name] ?? 0
        let player = arr[idx % arr.count]
        cursors[name] = (idx + 1) % arr.count

        // 同一时刻只响一段：只停掉上一次的播放器
        if let cur = currentPlayer, cur !== player, cur.isPlaying { cur.stop() }
        if player.isPlaying { player.stop() }
        if player.currentTime > 0 { player.currentTime = 0 }
        player.play()
        currentPlayer = player
    }

    private func pool(for name: String, url: URL) -> [AVAudioPlayer] {
        if let existing = pools[name] { return existing }
        var arr: [AVAudioPlayer] = []
        for _ in 0..<poolSize {
            guard let p = try? AVAudioPlayer(contentsOf: url) else { break }
            p.delegate = nil
            p.prepareToPlay()
            arr.append(p)
        }
        pools[name] = arr
        return arr
    }
}
