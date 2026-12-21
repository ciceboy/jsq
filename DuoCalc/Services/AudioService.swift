import AVFoundation
import Foundation

final class AudioService {
    static let shared = AudioService()

    /// 每个资源名预建一组播放器并 prepareToPlay，轮转复用。
    /// - 强引用长期持有：避免播放结束回调 finishedPlaying: 发向已释放实例（保留上一轮的崩溃修复）
    /// - 复用已 prepareToPlay 的实例：避开 stop→重建 AudioQueue 造成的出声延迟
    /// - 轮转：同一实例两次使用之间隔开多次触发，短音效几乎不会撞上"仍在播放"
    private var pools: [String: [AVAudioPlayer]] = [:]
    private var cursors: [String: Int] = [:]
    /// 当前正在播放的实例，用于 O(1) 互斥（同一时刻只响一段音频）
    private var currentPlayer: AVAudioPlayer?
    private let poolSize = 4

    private init() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, options: [.mixWithOthers])
        try? session.setActive(true)
    }

    /// 普通按键音。packID == "off" 时不播放。
    func play(packID: String, isDigit: Bool) {
        if packID == "off" { return }
        playResource(packID + (isDigit ? "_d" : "_o"))
    }

    /// 播放一条搞笑语音，会打断正在播放的按键音或其他语音。
    func playFun(_ sound: FunSound) {
        playResource(sound.file)
    }

    func playFunRandom() {
        guard let sound = FunSound.all.randomElement() else { return }
        playFun(sound)
    }

    private func playResource(_ name: String) {
        guard let url = Bundle.main.url(forResource: name, withExtension: "wav") else { return }

        let arr = pool(for: name, url: url)
        guard !arr.isEmpty else { return }

        // 轮转取下一个实例，避免连续复用同一个正在播放的播放器
        let idx = cursors[name] ?? 0
        let player = arr[idx % arr.count]
        cursors[name] = (idx + 1) % arr.count

        // 同一时刻只响一段：只停掉上一次的播放器，O(1)，不遍历全部缓存
        if let cur = currentPlayer, cur !== player, cur.isPlaying { cur.stop() }

        // 仅在确有残留进度时才归零，避免每次按键都触发一次 seek
        if player.isPlaying { player.stop() }
        if player.currentTime > 0 { player.currentTime = 0 }
        player.play()
        currentPlayer = player
    }

    /// 首次使用某资源时预建整组播放器并 prepareToPlay，之后一直缓存复用。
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
