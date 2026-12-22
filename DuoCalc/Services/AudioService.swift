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

    /// 钢琴音阶键位 → 音符文件名（ nil 表示静音：退格、−、+、= 及所有功能/科学键）。
    /// 音高按低音 sol → sol′ 连续上行排布：
    /// ( ) G3 · 0 A3 · . B3 · 1 C4 … 7 B4 · 8 C5 · 9 D5 · C E5 · ÷ F5 · × G5
    static func scaleNote(for key: CalcKey) -> String? {
        switch key {
        case .openParen, .closeParen: return "scale_g3"
        case .digit("0"): return "scale_a3"
        case .dot: return "scale_b3"
        case .digit("1"): return "scale_c4"
        case .digit("2"): return "scale_d4"
        case .digit("3"): return "scale_e4"
        case .digit("4"): return "scale_f4"
        case .digit("5"): return "scale_g4"
        case .digit("6"): return "scale_a4"
        case .digit("7"): return "scale_b4"
        case .digit("8"): return "scale_c5"
        case .digit("9"): return "scale_d5"
        case .clear: return "scale_e5"
        case .divide: return "scale_f5"
        case .multiply: return "scale_g5"
        default: return nil
        }
    }

    /// 钢琴音阶按键音：走同样的低延迟系统音效通道，静音键直接忽略。
    func playScale(key: CalcKey) {
        guard let name = Self.scaleNote(for: key) else { return }
        audioQueue.async { [weak self] in
            guard let self else { return }
            if let sid = self.systemSound(for: name) {
                AudioServicesPlaySystemSound(sid)
            } else {
                self.playViaPlayer(name)
            }
        }
    }

    /// 设置页试听：播放一小段上行音阶（do re mi fa sol）。
    func playScaleDemo() {
        let notes = ["scale_c4", "scale_d4", "scale_e4", "scale_f4", "scale_g4"]
        for (i, name) in notes.enumerated() {
            audioQueue.asyncAfter(deadline: .now() + Double(i) * 0.13) { [weak self] in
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
