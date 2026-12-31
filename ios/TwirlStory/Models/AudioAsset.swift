import Foundation
import SwiftData

/// 阶段 2 使用：某个故事页面对应的录音或生成音频
@Model
final class AudioAsset {
    @Attribute(.unique) var id: UUID
    var pageID: UUID
    var voiceID: UUID
    var filePath: String
    var sourceRaw: String        // record / clone / system
    var duration: Double
    var createdAt: Date

    init(id: UUID = UUID(), pageID: UUID, voiceID: UUID, filePath: String, sourceRaw: String, duration: Double, createdAt: Date = Date()) {
        self.id = id
        self.pageID = pageID
        self.voiceID = voiceID
        self.filePath = filePath
        self.sourceRaw = sourceRaw
        self.duration = duration
        self.createdAt = createdAt
    }
}
