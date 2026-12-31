import Foundation
import AVFoundation

/// 阶段 1 的讲述声音：系统朗读（AVSpeechSynthesizer）。
/// 阶段 2 会在这里按「本人录音 → 个人声音 → 系统朗读」匹配音频。
final class SpeechService: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    private let synthesizer = AVSpeechSynthesizer()

    @Published var isSpeaking = false
    @Published var progress: Double = 0

    /// 当前页自然读完后回调（在主线程）
    var onFinish: (() -> Void)?

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        // 宝宝模式需要后台/锁屏继续播放
        try? session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? session.setActive(true)
    }

    /// speed: 0.8 / 1.0 / 1.2
    func speak(_ text: String, speed: Double = 1.0) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        synthesizer.stopSpeaking(at: .immediate)
        configureAudioSession()
        let utterance = AVSpeechUtterance(string: trimmed)
        utterance.voice = AVSpeechSynthesisVoice(language: "zh-CN")
        let rate = Float(Double(AVSpeechUtteranceDefaultSpeechRate) * speed)
        utterance.rate = min(AVSpeechUtteranceMaximumSpeechRate, max(AVSpeechUtteranceMinimumSpeechRate, rate))
        utterance.pitchMultiplier = 1.05
        progress = 0
        isSpeaking = true
        synthesizer.speak(utterance)
    }

    func pause() {
        synthesizer.pauseSpeaking(at: .word)
    }

    func resume() {
        synthesizer.continueSpeaking()
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
        isSpeaking = false
    }

    // MARK: - AVSpeechSynthesizerDelegate

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        DispatchQueue.main.async { self.isSpeaking = true }
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        DispatchQueue.main.async {
            self.isSpeaking = false
            self.progress = 1
            self.onFinish?()
        }
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        DispatchQueue.main.async { self.isSpeaking = false }
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, willSpeakRangeOfSpeechString characterRange: NSRange, utterance: AVSpeechUtterance) {
        let total = max(1, (utterance.speechString as NSString).length)
        let value = Double(characterRange.location + characterRange.length) / Double(total)
        DispatchQueue.main.async { self.progress = min(1, max(0, value)) }
    }
}
