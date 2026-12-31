import Foundation
import SwiftData

enum VoiceType: String, Codable {
    case record      // 逐页真实录音
    case personal    // 苹果「个人声音」本机合成
    case system      // 系统朗读（不落库，仅 NarratorSheet 伪行使用）

    var label: String {
        switch self {
        case .record: return "逐页录音"
        case .personal: return "个人声音"
        case .system: return "系统朗读"
        }
    }
}

/// 阶段 2：讲述人（爸爸、妈妈、奶奶……）。
/// 声音跟着讲述人走，而不是绑在某个故事的某一页上；
/// 每一页的音频放在 AudioAsset（pageID × voiceID）里。
@Model
final class VoiceProfile {
    @Attribute(.unique) var id: UUID
    var name: String
    var typeRaw: String          // record / personal
    var voiceIdentifier: String  // personal：选用的系统个人声音标识
    var colorHex: String         // 头像圆底色
    var isEnabled: Bool
    var createdAt: Date

    init(id: UUID = UUID(),
         name: String,
         typeRaw: String,
         voiceIdentifier: String = "",
         colorHex: String = "#93A5B8",
         isEnabled: Bool = false,
         createdAt: Date = Date()) {
        self.id = id
        self.name = name
        self.typeRaw = typeRaw
        self.voiceIdentifier = voiceIdentifier
        self.colorHex = colorHex
        self.isEnabled = isEnabled
        self.createdAt = createdAt
    }

    var type: VoiceType { VoiceType(rawValue: typeRaw) ?? .record }

    /// 个人声音是否已经可用（已授权且系统里有可选声音）
    var personalVoiceReady: Bool {
        type == .personal && PersonalVoiceService.voice(for: self) != nil
    }
}
