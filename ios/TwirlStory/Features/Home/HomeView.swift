import SwiftUI
import SwiftData

struct HomeView: View {
    @Environment(AppCoordinator.self) private var coordinator
    @Query(sort: \Story.sortIndex) private var stories: [Story]
    @Query(sort: \StoryCharacter.sortIndex) private var characters: [StoryCharacter]
    @Query(sort: \PlaybackProgress.updatedAt, order: .reverse) private var progresses: [PlaybackProgress]
    @State private var showCharacters = false

    private var builtinStories: [Story] {
        stories.filter { $0.source == .builtin && $0.status == .published && !$0.sortedPages.isEmpty }
    }

    private var recommended: [Story] {
        Array(builtinStories.prefix(4))
    }

    private var continueItem: (story: Story, page: Int)? {
        guard let p = progresses.first,
              let s = stories.first(where: { $0.id == p.storyID && $0.status == .published }) else { return nil }
        return (s, p.pageIndex)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                header
                heroCard
                sectionHeader("为宝宝推荐", trailing: "全部") { coordinator.selectedTab = 1 }
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    ForEach(recommended) { story in
                        StoryCard(story: story, characterName: characterName(for: story)) {
                            coordinator.openNarrator(for: story)
                        }
                    }
                }
                parentsCard
                sectionHeader("认识小伙伴", trailing: "图鉴") { showCharacters = true }
                characterRow
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .background(Theme.screen.ignoresSafeArea())
        .sheet(isPresented: $showCharacters) { CharactersView() }
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Twirl Story")
                    .font(.system(size: 24, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.ink)
                Text("今天想听什么故事？")
                    .font(.system(size: 12, design: .rounded))
                    .foregroundStyle(Theme.ink2)
            }
            Spacer()
            Button {
                coordinator.selectedTab = 3
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(Color.white))
                    .overlay(Circle().stroke(Theme.line, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("设置")
        }
    }

    private var heroCard: some View {
        let target = continueItem?.story ?? recommended.first
        return Button {
            if let story = target { coordinator.openNarrator(for: story) }
        } label: {
            ZStack(alignment: .bottom) {
                FillImage(name: "hero-family")
                LinearGradient(colors: [.clear, Color.black.opacity(0.55)], startPoint: .init(x: 0.5, y: 0.35), endPoint: .bottom)
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("今天想听什么故事？")
                            .font(.system(size: 17, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                        Text("蓝呼呼、红涂涂和两只小鸡在等你")
                            .font(.system(size: 11, design: .rounded))
                            .foregroundStyle(.white.opacity(0.92))
                    }
                    Spacer()
                    Text("开始听故事")
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.ink)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(Theme.yellow))
                }
                .padding(12)
            }
            .frame(height: 170)
            .clipShape(RoundedRectangle(cornerRadius: 22))
        }
        .buttonStyle(.plain)
    }

    private var parentsCard: some View {
        Button {
            coordinator.selectedTab = 3
        } label: {
            HStack(spacing: 10) {
                FillImage(name: "parents")
                    .frame(width: 54, height: 54)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                VStack(alignment: .leading, spacing: 2) {
                    Text("爸爸妈妈的故事")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.ink)
                    Text("听听熟悉的声音，感受亲密陪伴。")
                        .font(.system(size: 11, design: .rounded))
                        .foregroundStyle(Theme.ink2)
                }
                Spacer()
                Text("家庭声音库")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(Theme.yellow))
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 18).fill(Theme.softCoral))
        }
        .buttonStyle(.plain)
    }

    private var characterRow: some View {
        HStack(spacing: 4) {
            ForEach(characters) { c in
                Button {
                    showCharacters = true
                } label: {
                    VStack(spacing: 3) {
                        FillImage(name: c.assetName)
                            .frame(width: 44, height: 44)
                            .clipShape(Circle())
                            .background(Circle().fill(Color.white))
                            .overlay(Circle().stroke(Color.white, lineWidth: 2))
                        Text(c.name)
                            .font(.system(size: 10, design: .rounded))
                            .foregroundStyle(Theme.ink2)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func sectionHeader(_ title: String, trailing: String, action: @escaping () -> Void) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.ink)
            Spacer()
            Button(trailing, action: action)
                .font(.system(size: 12, design: .rounded))
                .foregroundStyle(Theme.ink2)
        }
    }

    private func characterName(for story: Story) -> String {
        guard let id = story.characterIDs.first,
              let c = characters.first(where: { $0.id == id }) else { return "" }
        return c.name
    }
}

struct StoryCard: View {
    let story: Story
    let characterName: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                FillImage(name: story.coverAsset)
                    .frame(height: 84)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                Text(story.title)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                Text("\(story.sortedPages.count) 页 · \(story.category)故事" + (characterName.isEmpty ? "" : " · \(characterName)"))
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(Theme.ink2)
                    .lineLimit(1)
            }
            .padding(8)
            .background(RoundedRectangle(cornerRadius: 18).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}
