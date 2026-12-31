import SwiftUI
import SwiftData

struct StoryLibraryView: View {
    @Environment(AppCoordinator.self) private var coordinator
    @Query(sort: \Story.sortIndex) private var stories: [Story]
    @Query(sort: \StoryCharacter.sortIndex) private var characters: [StoryCharacter]
    @Query(sort: \PlaybackProgress.updatedAt, order: .reverse) private var progresses: [PlaybackProgress]

    @State private var query = ""
    @State private var ageFilter = "all"
    @State private var typeFilter = "all"

    private let ageOptions: [LabeledOption] = [
        LabeledOption(id: "all", label: "全部"),
        LabeledOption(id: "0-1", label: "0–1 岁"),
        LabeledOption(id: "1-2", label: "1–2 岁"),
        LabeledOption(id: "2-3", label: "2–3 岁"),
        LabeledOption(id: "mine", label: "我的故事")
    ]

    private let typeOptions: [LabeledOption] = [
        LabeledOption(id: "all", label: "全部类型"),
        LabeledOption(id: "生活", label: "生活"),
        LabeledOption(id: "睡前", label: "睡前"),
        LabeledOption(id: "认知", label: "认知"),
        LabeledOption(id: "动物", label: "动物"),
        LabeledOption(id: "冒险", label: "冒险")
    ]

    private var filtered: [Story] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return stories.filter { story in
            if story.sortedPages.isEmpty { return false }
            // 主列表只展示已发布故事；「我的故事」展示自己的全部故事（含草稿）
            if ageFilter == "mine" {
                if !story.isUserStory { return false }
            } else if story.status != .published {
                return false
            }
            if ageFilter != "all" && ageFilter != "mine" && story.ageRange != ageFilter { return false }
            if typeFilter != "all" && story.category != typeFilter { return false }
            if !q.isEmpty {
                let charText = story.characterIDs
                    .compactMap { id in characters.first(where: { $0.id == id }) }
                    .map { $0.name + $0.englishName }
                    .joined()
                let haystack = story.title + story.category + charText + story.sortedPages.map(\.text).joined()
                if !haystack.localizedCaseInsensitiveContains(q) { return false }
            }
            return true
        }
    }

    private var continueItem: (story: Story, page: Int)? {
        guard let p = progresses.first,
              let s = stories.first(where: { $0.id == p.storyID && $0.status == .published && !$0.sortedPages.isEmpty }) else { return nil }
        return (s, min(p.pageIndex, max(0, s.sortedPages.count - 1)))
    }

    private var showContinue: Bool {
        ageFilter == "all" && typeFilter == "all" && query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    Text("故事库")
                        .font(.system(size: 24, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.ink)
                    Spacer()
                    Text("共 \(filtered.count) 个故事")
                        .font(.system(size: 12, design: .rounded))
                        .foregroundStyle(Theme.ink2)
                }

                searchField

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 7) {
                        ForEach(ageOptions) { option in
                            Button { ageFilter = option.id } label: {
                                ChipLabel(title: option.label, isOn: ageFilter == option.id)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: 7, alignment: .leading)], alignment: .leading, spacing: 7) {
                    ForEach(typeOptions) { option in
                        Button { typeFilter = option.id } label: {
                            ChipLabel(title: option.label, isOn: typeFilter == option.id)
                        }
                        .buttonStyle(.plain)
                    }
                }

                if showContinue, let item = continueItem {
                    continueCard(story: item.story, page: item.page)
                }

                if filtered.isEmpty {
                    Text("没有找到故事，换个关键词或筛选试试")
                        .font(.system(size: 13, design: .rounded))
                        .foregroundStyle(Theme.ink2)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 28)
                } else {
                    ForEach(filtered) { story in
                        Button {
                            coordinator.openNarrator(for: story)
                        } label: {
                            storyRow(story)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .background(Theme.screen.ignoresSafeArea())
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Theme.ink2)
            TextField("搜索故事、角色或主题", text: $query)
                .font(.system(size: 14, design: .rounded))
                .foregroundStyle(Theme.ink)
                .autocorrectionDisabled()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Capsule().fill(Color.white))
        .overlay(Capsule().stroke(Theme.line, lineWidth: 1))
    }

    private func continueCard(story: Story, page: Int) -> some View {
        let total = max(1, story.sortedPages.count)
        let fraction = Double(page + 1) / Double(total)
        return Button {
            coordinator.openNarrator(for: story)
        } label: {
            HStack(spacing: 10) {
                FillImage(name: story.coverAsset)
                    .frame(width: 46, height: 46)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 3) {
                    Text("继续听 · 上次听到第 \(page + 1) 页")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.ink2)
                    Text(story.title)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.ink)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.white)
                            Capsule().fill(Theme.blue).frame(width: geo.size.width * fraction)
                        }
                    }
                    .frame(height: 4)
                }
            }
            .padding(8)
            .padding(.trailing, 4)
            .background(RoundedRectangle(cornerRadius: 16).fill(Theme.creamDeep))
        }
        .buttonStyle(.plain)
    }

    private func storyRow(_ story: Story) -> some View {
        HStack(spacing: 10) {
            FillImage(name: story.coverAsset)
                .frame(width: 48, height: 48)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 2) {
                Text(story.title)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                Text(metaText(for: story))
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(Theme.ink2)
                    .lineLimit(1)
            }
            Spacer()
            if story.status == .draft {
                TagBadge(text: "草稿", background: Theme.orangeSoft, foreground: Theme.orangeInk)
            }
            if let c = mainCharacter(for: story) {
                FillImage(name: c.assetName)
                    .frame(width: 28, height: 28)
                    .clipShape(Circle())
                    .background(Circle().fill(Color.white))
            }
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line, lineWidth: 1))
    }

    private func metaText(for story: Story) -> String {
        var parts: [String] = ["\(story.sortedPages.count) 页"]
        if story.isUserStory {
            parts.append(story.status == .draft ? "我的故事 · 草稿" : "我的故事 · 已发布")
        } else {
            parts.append("\(story.category)故事")
        }
        if let c = mainCharacter(for: story) { parts.append(c.name) }
        return parts.joined(separator: " · ")
    }

    private func mainCharacter(for story: Story) -> StoryCharacter? {
        guard let id = story.characterIDs.first else { return nil }
        return characters.first(where: { $0.id == id })
    }
}
