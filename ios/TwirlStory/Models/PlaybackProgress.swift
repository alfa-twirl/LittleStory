import Foundation
import SwiftData

@Model
final class PlaybackProgress {
    @Attribute(.unique) var storyID: UUID
    var pageIndex: Int
    var updatedAt: Date

    init(storyID: UUID, pageIndex: Int, updatedAt: Date = Date()) {
        self.storyID = storyID
        self.pageIndex = pageIndex
        self.updatedAt = updatedAt
    }
}
