import Foundation
import SwiftData

private struct SeedStory {
    let title: String
    let category: String
    let age: String
    let cover: String
    let charID: String
    let pages: [String]
}

/// 首次启动时写入六位角色、内置故事与默认设置
enum SeedData {
    private static let builtinStories: [SeedStory] = [
        SeedStory(title: "小鸭子学游泳", category: "动物", age: "1-2", cover: "story-duck", charID: "chick",
                  pages: ["小鸭子扑通一声，跳进了水里。", "水花溅得好高，小鸭子笑了。", "小鸭子找到了一片大荷叶。", "它躲在荷叶下面，眨眨眼睛。", "天黑了，小鸭子游回家找妈妈。"]),
        SeedStory(title: "小熊去公园", category: "生活", age: "1-2", cover: "story-bear", charID: "hoo",
                  pages: ["今天，小熊起床了。", "小熊穿上鞋子，准备去公园玩。", "到了公园，小熊看到一只漂亮的小蝴蝶。", "小熊开心地说：你好，小蝴蝶！"]),
        SeedStory(title: "小兔找月亮", category: "睡前", age: "1-2", cover: "story-moon", charID: "toodloo",
                  pages: ["天黑了，小兔想找月亮。", "月亮躲在云朵后面，不出来。", "小兔爬上小山坡，轻轻喊：月亮，你在哪儿？", "月亮探出头，笑着说：晚安，小兔。"]),
        SeedStory(title: "彩虹在哪里", category: "认知", age: "0-1", cover: "story-rainbow", charID: "peekaboo",
                  pages: ["雨停了，天空出现了一座彩虹桥。", "躲躲问：彩虹的尽头有什么呢？", "原来，是一群好朋友在等它。"]),
        SeedStory(title: "躲躲捉迷藏", category: "生活", age: "1-2", cover: "story-fox", charID: "peekaboo",
                  pages: ["躲躲藏在大红船后面。", "红涂涂问：躲躲，你在哪儿呀？", "躲躲探出头，咯咯笑：我在这儿！", "大家找到躲躲啦。"]),
        SeedStory(title: "大红船出海", category: "冒险", age: "2-3", cover: "story-rainbow", charID: "big-red-boat",
                  pages: ["今天，大红船要出海啦。", "蓝呼呼拉响汽笛，呜——", "红涂涂唱起了歌。", "两只小鸡跟着拍手，真开心！"])
    ]

    @MainActor
    static func seedIfNeeded(context: ModelContext) {
        let charCount = (try? context.fetchCount(FetchDescriptor<StoryCharacter>())) ?? 0
        if charCount == 0 {
            let chars: [StoryCharacter] = [
                StoryCharacter(id: "hoo", name: "蓝呼呼", englishName: "Great BigHoo", colorHex: "#1F8FC4", traitText: "个子最大，喜欢探索，负责发现新事物。", assetName: "hoo", sortIndex: 0),
                StoryCharacter(id: "toodloo", name: "红涂涂", englishName: "Toodloo", colorHex: "#F2614B", traitText: "爱唱歌、爱跳舞，是家里的开心果。", assetName: "toodloo", sortIndex: 1),
                StoryCharacter(id: "chickedy", name: "奇奇", englishName: "Chickedy", colorHex: "#F7C63F", traitText: "黄色双胞胎之一，爱跟着哥哥姐姐转。", assetName: "chickedy", sortIndex: 2),
                StoryCharacter(id: "chick", name: "叽叽", englishName: "Chick", colorHex: "#DB9315", traitText: "黄色双胞胎之一，好奇心满满。", assetName: "chick", sortIndex: 3),
                StoryCharacter(id: "peekaboo", name: "躲躲", englishName: "Peekaboo", colorHex: "#F8A04A", traitText: "害羞的小家伙，喜欢躲在大红船上。", assetName: "peekaboo", sortIndex: 4),
                StoryCharacter(id: "big-red-boat", name: "大红船", englishName: "Big Red Boat", colorHex: "#D92D36", traitText: "Twirlywoos 一家住的大红船。", assetName: "big-red-boat", sortIndex: 5)
            ]
            chars.forEach { context.insert($0) }
        }

        let storyCount = (try? context.fetchCount(FetchDescriptor<Story>())) ?? 0
        if storyCount == 0 {
            for (i, item) in builtinStories.enumerated() {
                let story = Story(title: item.title,
                                  category: item.category,
                                  ageRange: item.age,
                                  coverAsset: item.cover,
                                  sourceRaw: StorySource.builtin.rawValue,
                                  statusRaw: StoryStatus.published.rawValue,
                                  characterIDs: [item.charID],
                                  sortIndex: i)
                context.insert(story)
                for (pi, text) in item.pages.enumerated() {
                    let page = StoryPage(pageIndex: pi, text: text, imageAsset: item.cover, characterIDs: [item.charID])
                    page.story = story
                    context.insert(page)
                }
            }
        }

        let voiceCount = (try? context.fetchCount(FetchDescriptor<VoiceProfile>())) ?? 0
        if voiceCount == 0 {
            context.insert(VoiceProfile(name: "妈妈", typeRaw: VoiceType.record.rawValue, colorHex: "#F2614B"))
            context.insert(VoiceProfile(name: "爸爸", typeRaw: VoiceType.personal.rawValue, colorHex: "#0F76A6"))
        }

        let settingsCount = (try? context.fetchCount(FetchDescriptor<AppSettings>())) ?? 0
        if settingsCount == 0 {
            context.insert(AppSettings())
        }

        try? context.save()
    }
}
