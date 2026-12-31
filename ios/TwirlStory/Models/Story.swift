import Foundation
import SwiftData

enum StorySource: String, Codable {
    case builtin, handwritten, ai, imported
}

enum StoryStatus: String, Codable {
    case draft, published
}

@Model
final class Story {
    @Attribute(.unique) var id: UUID
    var title: String
    var category: String
    var ageRange: String
    var coverAsset: String
    var sourceRaw: String
    var statusRaw: String
    var characterIDs: [String]
    var createdAt: Date
    var sortIndex: Int

    @Relationship(deleteRule: .cascade, inverse: \StoryPage.story)
    var pages: [StoryPage] = []

    init(id: UUID = UUID(),
         title: String,
         category: String,
         ageRange: String,
         coverAsset: String,
         sourceRaw: String,
         statusRaw: String,
         characterIDs: [String] = [],
         createdAt: Date = Date(),
         sortIndex: Int = 0) {
        self.id = id
        self.title = title
        self.category = category
        self.ageRange = ageRange
        self.coverAsset = coverAsset
        self.sourceRaw = sourceRaw
        self.statusRaw = statusRaw
        self.characterIDs = characterIDs
        self.createdAt = createdAt
        self.sortIndex = sortIndex
    }

    var source: StorySource { StorySource(rawValue: sourceRaw) ?? .handwritten }
    var status: StoryStatus { StoryStatus(rawValue: statusRaw) ?? .draft }
    var isUserStory: Bool { source != .builtin }
    var sortedPages: [StoryPage] { pages.sorted { $0.pageIndex < $1.pageIndex } }
}
