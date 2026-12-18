import AVFoundation
import Foundation

final class AudioService {
    static let shared = AudioService()

    private var player: AVAudioPlayer?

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

    private func makePlayer(_ url: URL) -> AVAudioPlayer? {
        guard let p = try? AVAudioPlayer(contentsOf: url) else { return nil }
        p.prepareToPlay()
        if p.isPlaying { p.stop() }
        player = p
        return p
    }
}
