import Foundation
import AVFoundation

enum PersonalVoiceAuthState {
    case unsupported   // 设备 / 系统不支持（模拟器、未创建过个人声音的旧机型等）
    case denied        // 家长拒绝了授权，需到系统设置开启
    case authorized    // 可以使用个人声音
}

/// 苹果「个人声音」（iOS 17+）：
/// 家长在系统 设置 → 辅助功能 → 个人声音 里用自己的嗓音创建声音后，
/// App 申请授权即可用该声音在本机朗读任何故事文字。
/// 声音的生成与合成全部在设备上完成，录音不会离开手机。
enum PersonalVoiceService {
    static var currentStatus: PersonalVoiceAuthState {
        switch AVSpeechSynthesizer.personalVoiceAuthorizationStatus {
        case .authorized: return .authorized
        case .denied: return .denied
        case .notDetermined, .unsupported: return .unsupported
        @unknown default: return .unsupported
        }
    }

    /// 弹出系统授权弹窗（仅未决定时真正弹窗，其余直接回调当前状态）
    static func requestAuthorization(_ completion: @escaping (PersonalVoiceAuthState) -> Void) {
        AVSpeechSynthesizer.requestPersonalVoiceAuthorization { status in
            DispatchQueue.main.async {
                switch status {
                case .authorized: completion(.authorized)
                case .denied: completion(.denied)
                case .notDetermined, .unsupported: completion(.unsupported)
                @unknown default: completion(.unsupported)
                }
            }
        }
    }

    /// 系统里可用的个人声音列表
    static func personalVoices() -> [AVSpeechSynthesisVoice] {
        AVSpeechSynthesisVoice.speechVoices().filter { $0.voiceTraits.contains(.isPersonalVoice) }
    }

    /// 讲述人选用的个人声音；未指定时回退到第一个
    static func voice(for profile: VoiceProfile) -> AVSpeechSynthesisVoice? {
        let voices = personalVoices()
        if let id = profile.voiceIdentifier.isEmpty ? nil : profile.voiceIdentifier,
           let picked = voices.first(where: { $0.identifier == id }) {
            return picked
        }
        return voices.first
    }
}
