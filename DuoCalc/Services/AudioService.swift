import AVFoundation
import Foundation

final class AudioService {
    static let shared = AudioService()

    /// 长期持有一组播放器，按资源名缓存。
    /// 关键修复：AVAudioPlayer 播放结束时会通过 performSelector 派发 finishedPlaying:，
    /// 若在这条延迟回调尚未执行时释放播放器实例，主线程 runloop 会向已释放对象发消息，
    /// 触发 EXC_BAD_ACCESS（正是崩溃日志里的现象）。
    /// 因此这里对创建过的播放器保持强引用、永不中途释放；重复播放只 stop + 归零后复用。
    private var players: [String: AVAudioPlayer] = [:]

    private init() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, options: [.mixWithOthers])
        try? session.setActive(true)
    }

    /// 普通按键音。packID == "off" 时不播放。
    func play(packID: String, isDigit: Bool) {
        if packID == "off" { return }
        let name = packID + (isDigit ? "_d" : "_o")
        playResource(name)
    }

    /// 播放一条搞笑语音，会打断正在播放的按键音或其他语音。
    func playFun(_ sound: FunSound) {
        playResource(sound.file)
    }

    func playFunRandom() {
        guard let sound = FunSound.all.randomElement() else { return }
        playFun(sound)
    }

    /// 复用已有播放器或创建后长期缓存；播放前先停掉其他音频，再 stop + 归零自身后播放。
    private func playResource(_ name: String) {
        guard let url = Bundle.main.url(forResource: name, withExtension: "wav") else { return }

        let player: AVAudioPlayer
        if let cached = players[name] {
            player = cached
        } else {
            guard let p = try? AVAudioPlayer(contentsOf: url) else { return }
            // 不接收播放完成回调，避免系统派发的延迟回调指向本对象
            p.delegate = nil
            p.prepareToPlay()
            // 单例强引用，长期持有，不再反复创建/释放
            players[name] = p
            player = p
        }

        // 互斥：同一时刻只保留一段音频在播放（先停掉其他实例）
        for p in players.values where p !== player {
            if p.isPlaying { p.stop() }
        }

        // 复用同一个实例：先停再归零，避免快速连按时重复 play 叠加
        if player.isPlaying { player.stop() }
        player.currentTime = 0
        player.play()
    }
}
