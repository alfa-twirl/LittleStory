import Foundation
import AVFoundation

/// 播放家庭录音：AVAudioPlayer 封装。
/// 支持变速（0.8 / 1.0 / 1.2）、进度回调与自然读完回调，与 SpeechService 对齐。
final class AudioPlayerService: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published var progress: Double = 0
    @Published var isPlaying = false

    /// 当前音频自然播完时回调（主线程）
    var onFinish: (() -> Void)?

    private var player: AVAudioPlayer?
    private var timer: Timer?

    /// filePath 为 AudioAsset.filePath（文件名），经 VoiceFiles 解析
    func play(filePath: String, rate: Double = 1.0) {
        play(url: VoiceFiles.url(forFilePath: filePath), rate: rate)
    }

    func play(url: URL, rate: Double = 1.0) {
        stop()
        guard FileManager.default.fileExists(atPath: url.path),
              let p = try? AVAudioPlayer(contentsOf: url) else {
            // 文件缺失时直接结束本页，交给上层翻页，避免卡住
            DispatchQueue.main.async { self.onFinish?() }
            return
        }
        p.enableRate = true
        p.rate = Float(max(0.5, min(1.5, rate)))
        p.delegate = self
        p.prepareToPlay()
        p.play()
        player = p
        isPlaying = true
        progress = 0
        startTimer()
    }

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            guard let self, let p = self.player, p.duration > 0 else { return }
            self.progress = min(1, max(0, p.currentTime / p.duration))
        }
    }

    func pause() {
        player?.pause()
        isPlaying = false
    }

    func resume() {
        player?.play()
        isPlaying = true
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        player?.stop()
        player = nil
        isPlaying = false
        progress = 0
    }

    // MARK: - AVAudioPlayerDelegate

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        DispatchQueue.main.async {
            self.timer?.invalidate()
            self.timer = nil
            self.isPlaying = false
            self.progress = 1
            self.onFinish?()
        }
    }
}
