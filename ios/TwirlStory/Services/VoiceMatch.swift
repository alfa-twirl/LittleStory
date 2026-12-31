import Foundation
import SwiftData
import AVFoundation

/// 播放某页时最终采用的声音来源。
/// 按设计稿顺序匹配：本人录音 → 个人声音 → 系统朗读。
enum PageVoiceSource {
    case recorded(AudioAsset)              // 该讲述人录过这一页
    case personalVoice(AVSpeechSynthesisVoice?) // 用该讲述人的个人声音合成
    case system                            // 系统朗读兜底
}

/// 家庭声音匹配的统一入口，供播放器、编辑器试听、声音库统计共用。
enum VoiceMatch {
    /// 有效讲述人：讲述人被删除后自动回退系统朗读
    static func narrator(id: UUID?, profiles: [VoiceProfile]) -> VoiceProfile? {
        guard let id else { return nil }
        return profiles.first(where: { $0.id == id })
    }

    static func recordedAsset(pageID: UUID, voiceID: UUID, assets: [AudioAsset]) -> AudioAsset? {
        assets.first(where: { $0.pageID == pageID && $0.voiceID == voiceID && $0.sourceRaw == "record" })
    }

    /// 某位讲述人已录制的页面数（跨故事去重）
    static func recordedPageCount(voiceID: UUID, assets: [AudioAsset]) -> Int {
        Set(assets.filter { $0.voiceID == voiceID && $0.sourceRaw == "record" }.map(\.pageID)).count
    }

    /// 讲述人在某个故事里的录音进度
    static func recordedPageCount(voiceID: UUID, story: Story, assets: [AudioAsset]) -> Int {
        let ids = Set(story.sortedPages.map(\.id))
        return assets.filter { $0.voiceID == voiceID && $0.sourceRaw == "record" && ids.contains($0.pageID) }.count
    }

    static func resolve(page: StoryPage, narrator: VoiceProfile?, assets: [AudioAsset]) -> PageVoiceSource {
        guard let narrator else { return .system }
        if let asset = recordedAsset(pageID: page.id, voiceID: narrator.id, assets: assets) {
            return .recorded(asset)
        }
        if narrator.type == .personal {
            return .personalVoice(PersonalVoiceService.voice(for: narrator))
        }
        return .system
    }

    /// 删除讲述人：连带清理其全部录音文件与 AudioAsset 记录
    static func deleteNarrator(_ profile: VoiceProfile, assets: [AudioAsset], context: ModelContext) {
        VoiceFiles.deleteAllFiles(voiceID: profile.id, assets: assets)
        for asset in assets where asset.voiceID == profile.id {
            context.delete(asset)
        }
        context.delete(profile)
        try? context.save()
    }
}

extension Double {
    /// 82.4 → "1:22"
    var voiceDurationText: String {
        let total = Int(self.rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
