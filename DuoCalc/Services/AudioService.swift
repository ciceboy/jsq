import AVFoundation
import Foundation

final class AudioService {
    static let shared = AudioService()

    private var player: AVAudioPlayer?
    private var funPlayer: AVAudioPlayer?

    private init() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, options: [.mixWithOthers])
        try? session.setActive(true)
    }

    func play(packID: String, isDigit: Bool) {
        if packID == "off" { return }

        let name = packID + (isDigit ? "_d" : "_o")
        guard let url = Bundle.main.url(forResource: name, withExtension: "wav") else { return }
        if let p = makePlayer(url) {
            p.play()
        }
    }

    /// 播放一条搞笑语音，会打断正在播放的语音或按键音。
    func playFun(_ sound: FunSound) {
        guard let url = Bundle.main.url(forResource: sound.file, withExtension: "wav") else { return }
        player?.stop()
        funPlayer?.stop()
        guard let p = try? AVAudioPlayer(contentsOf: url) else { return }
        p.prepareToPlay()
        funPlayer = p
        p.play()
    }

    func playFunRandom() {
        guard let sound = FunSound.all.randomElement() else { return }
        playFun(sound)
    }

    private func makePlayer(_ url: URL) -> AVAudioPlayer? {
        guard let p = try? AVAudioPlayer(contentsOf: url) else { return nil }
        p.prepareToPlay()
        if p.isPlaying { p.stop() }
        funPlayer?.stop()
        player = p
        return p
    }
}
