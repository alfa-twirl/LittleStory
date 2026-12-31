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
    /// voice: 指定语音（如苹果个人声音）；为空时自动挑选中文音质最高的系统语音
    /// personalVoice: 使用个人声音时必须开启，系统才会放行合成
    func speak(_ text: String, speed: Double = 1.0, voice: AVSpeechSynthesisVoice? = nil, personalVoice: Bool = false) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        synthesizer.stopSpeaking(at: .immediate)
        configureAudioSession()
        let utterance = AVSpeechUtterance(string: trimmed)
        if let voice {
            utterance.voice = voice
        } else {
            utterance.voice = SpeechService.bestChineseVoice() ?? AVSpeechSynthesisVoice(language: "zh-CN")
        }
        if personalVoice {
            utterance.personalVoiceActivationEnabled = true
        }
        let rate = Float(Double(AVSpeechUtteranceDefaultSpeechRate) * speed)
        utterance.rate = min(AVSpeechUtteranceMaximumSpeechRate, max(AVSpeechUtteranceMinimumSpeechRate, rate))
        utterance.pitchMultiplier = 1.05
        progress = 0
        isSpeaking = true
        synthesizer.speak(utterance)
    }

    /// 用已安装的中文（普通话）语音里质量最高的一个：优质(premium) > 增强(enhanced) > 默认(default)。
    /// 家长可以在 设置 → 辅助功能 → 朗读内容 → 语音 → 中文 里下载“增强/优质”音质，这里会自动选用。
    private static func bestChineseVoice() -> AVSpeechSynthesisVoice? {
        let chinese = AVSpeechSynthesisVoice.speechVoices().filter {
            $0.language.hasPrefix("zh-CN") || $0.language.hasPrefix("zh_CN")
        }
        return chinese.max { qualityRank($0.quality) < qualityRank($1.quality) }
    }

    private static func qualityRank(_ quality: AVSpeechSynthesisVoiceQuality) -> Int {
        switch quality {
        case .premium: return 3
        case .enhanced: return 2
        default: return 1
        }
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
