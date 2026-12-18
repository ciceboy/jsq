import AVFoundation
import Foundation

final class AudioService {
    static let shared = AudioService()

    private var player: AVAudioPlayer?
    private let synthesizer = AVSpeechSynthesizer()

    private init() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, options: [.mixWithOthers])
        try? session.setActive(true)
    }

    func play(packID: String, isDigit: Bool, cue: VoiceCue?) {
        if packID == "off" { return }

        if packID == "voice" {
            guard let cue else { return }
            // 构建时生成的 wav 若过短（空音频）则回退到系统中文语音合成
            if let url = voiceURL(cue: cue), let p = makePlayer(url), p.duration >= 0.15 {
                p.play()
                return
            }
            speak(cue.text)
            return
        }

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

    private func voiceURL(cue: VoiceCue) -> URL? {
        Bundle.main.url(forResource: "voice_\(cue.token)", withExtension: "wav")
    }

    private func speak(_ text: String) {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "zh-CN")
        utterance.rate = 0.58
        synthesizer.stopSpeaking(at: .immediate)
        synthesizer.speak(utterance)
    }
}
