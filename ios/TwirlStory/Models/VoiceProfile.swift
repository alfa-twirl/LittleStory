import Foundation
import SwiftData

/// 阶段 2 使用：爸爸、妈妈的声音配置
@Model
final class VoiceProfile {
    @Attribute(.unique) var id: UUID
    var name: String
    var typeRaw: String          // record / personal / system
    var isEnabled: Bool
    var createdAt: Date

    init(id: UUID = UUID(), name: String, typeRaw: String, isEnabled: Bool = false, createdAt: Date = Date()) {
        self.id = id
        self.name = name
        self.typeRaw = typeRaw
        self.isEnabled = isEnabled
        self.createdAt = createdAt
    }
}
