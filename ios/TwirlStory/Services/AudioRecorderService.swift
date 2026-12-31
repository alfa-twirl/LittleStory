import Foundation
import AVFoundation

/// 录音室专用：AVAudioRecorder 封装。
/// - 点开始 → 边录边输出电平（波形动画 + 计时）
/// - 点停止 → 返回临时文件 URL 与时长，试听满意后再「保存」落库
final class AudioRecorderService: NSObject, ObservableObject {
    @Published var isRecording = false
    @Published var elapsed: Double = 0
    @Published var levels: [Double] = Array(repeating: 0.06, count: 26)
    @Published var permissionDenied = false

    private var recorder: AVAudioRecorder?
    private var takeURL: URL?
    private var timer: Timer?

    func requestPermission(_ completion: @escaping (Bool) -> Void) {
        AVAudioApplication.requestRecordPermission { granted in
            DispatchQueue.main.async { completion(granted) }
        }
    }

    func startRecording() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playAndRecord, mode: .spokenAudio, options: [.defaultToSpeaker])
            try session.setActive(true)
        } catch {
            // 会话配置失败时仍尝试录音
        }

        let url = VoiceFiles.directory.appendingPathComponent("take-\(UUID().uuidString).m4a")
        let settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVSampleRateKey: 44_100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]
        guard let rec = try? AVAudioRecorder(url: url, settings: settings) else { return }
        rec.isMeteringEnabled = true
        rec.record()
        recorder = rec
        takeURL = url
        isRecording = true
        elapsed = 0
        levels = Array(repeating: 0.06, count: 26)

        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            guard let self, let rec = self.recorder else { return }
            rec.updateMeters()
            let db = rec.averagePower(forChannel: 0)          // -160...0 dB
            let level = Double(max(0, min(1, (db + 48) / 48)))
            self.elapsed = rec.currentTime
            self.levels.append(max(0.06, level))
            if self.levels.count > 26 { self.levels.removeFirst(self.levels.count - 26) }
        }
    }

    /// 停止录音。时长过短（< 0.4 秒）视为无效，自动丢弃。
    func stopRecording() -> (url: URL, duration: Double)? {
        timer?.invalidate()
        timer = nil
        guard let rec = recorder else { return nil }
        let seconds = rec.currentTime
        rec.stop()
        recorder = nil
        isRecording = false
        elapsed = 0
        guard let url = takeURL else { return nil }
        takeURL = nil

        if seconds < 0.4 {
            try? FileManager.default.removeItem(at: url)
            return nil
        }
        let asset = AVURLAsset(url: url)
        let real = CMTimeGetSeconds(asset.duration)
        return (url, real > 0 ? real : seconds)
    }

    /// 放弃本次录音
    func cancelRecording() {
        timer?.invalidate()
        timer = nil
        recorder?.stop()
        recorder = nil
        if let url = takeURL {
            try? FileManager.default.removeItem(at: url)
        }
        takeURL = nil
        isRecording = false
        elapsed = 0
        levels = Array(repeating: 0.06, count: 26)
    }
}
