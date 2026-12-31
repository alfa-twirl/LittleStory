import Foundation
import SwiftData

@Model
final class StoryPage {
    @Attribute(.unique) var id: UUID
    var pageIndex: Int
    var text: String
    var imageAsset: String
    var characterIDs: [String]
    var story: Story?

    init(id: UUID = UUID(), pageIndex: Int, text: String, imageAsset: String, characterIDs: [String] = []) {
        self.id = id
        self.pageIndex = pageIndex
        self.text = text
        self.imageAsset = imageAsset
        self.characterIDs = characterIDs
    }
}
