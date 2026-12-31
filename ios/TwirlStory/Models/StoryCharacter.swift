import Foundation
import SwiftData

/// 设计稿数据模型里的 Character（避免与 Swift.Character 重名，命名为 StoryCharacter）
@Model
final class StoryCharacter {
    @Attribute(.unique) var id: String
    var name: String
    var englishName: String
    var colorHex: String
    var traitText: String
    var assetName: String
    var sortIndex: Int

    init(id: String, name: String, englishName: String, colorHex: String, traitText: String, assetName: String, sortIndex: Int) {
        self.id = id
        self.name = name
        self.englishName = englishName
        self.colorHex = colorHex
        self.traitText = traitText
        self.assetName = assetName
        self.sortIndex = sortIndex
    }
}
