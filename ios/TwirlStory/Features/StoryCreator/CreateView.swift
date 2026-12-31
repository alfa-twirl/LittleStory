import SwiftUI
import SwiftData

struct EditorRoute: Identifiable {
    let id = UUID()
    var story: Story?
}

struct CreateView: View {
    @Environment(AppCoordinator.self) private var coordinator
    @Environment(\.modelContext) private var context
    @Query(sort: \Story.createdAt, order: .reverse) private var stories: [Story]
    @State private var editorRoute: EditorRoute?
    @State private var comingSoon: String?

    private var myStories: [Story] {
        stories.filter { $0.isUserStory }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("创作故事")
                        .font(.system(size: 24, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.ink)
                    Spacer()
                    TagBadge(text: "家长已解锁", background: Theme.yellow, foreground: Theme.ink)
                }

                HStack(alignment: .top, spacing: 8) {
                    createOption(title: "自己写", subtitle: "一页一句话，配上插画", background: Theme.blueSoft, symbol: "square.and.pencil") {
                        editorRoute = EditorRoute(story: nil)
                    }
                    createOption(title: "AI 帮忙写", subtitle: "阶段 4 开放 · 本地模板生成草稿", background: Theme.orangeSoft, symbol: "sparkles") {
                        comingSoon = "「AI 帮忙写」会在阶段 4 加入：先用本地模板生成标题、分页文字和插画描述，家长确认后再进入故事库。"
                    }
                    createOption(title: "导入故事", subtitle: "阶段 4 开放 · TXT / PDF / Word", background: Theme.yellowSoft, symbol: "square.and.arrow.down") {
                        comingSoon = "「导入故事」会在阶段 4 加入：支持 TXT、PDF、Word 和粘贴文字，自动拆分成适合宝宝阅读的页面。"
                    }
                }

                HStack {
                    Text("我的故事")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.ink)
                    Spacer()
                    Text("草稿 \(myStories.filter { $0.status == .draft }.count) · 已发布 \(myStories.filter { $0.status == .published }.count)")
                        .font(.system(size: 12, design: .rounded))
                        .foregroundStyle(Theme.ink2)
                }

                if myStories.isEmpty {
                    Text("还没有自己的故事，点「自己写」开始吧。")
                        .font(.system(size: 13, design: .rounded))
                        .foregroundStyle(Theme.ink2)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 20)
                } else {
                    ForEach(myStories) { story in
                        Button {
                            editorRoute = EditorRoute(story: story)
                        } label: {
                            myStoryRow(story)
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            Button {
                                editorRoute = EditorRoute(story: story)
                            } label: {
                                Label("编辑故事", systemImage: "pencil")
                            }
                            Button(role: .destructive) {
                                delete(story)
                            } label: {
                                Label("删除故事", systemImage: "trash")
                            }
                        }
                    }
                }

                Text("创作前需要家长验证；保存草稿不会发布给宝宝，保存并发布后进入故事库。")
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(Theme.ink2)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Theme.chipBg))
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .background(Theme.screen.ignoresSafeArea())
        .sheet(item: $editorRoute) { route in
            StoryEditorView(editing: route.story)
        }
        .alert("阶段 4 开放", isPresented: Binding(get: { comingSoon != nil }, set: { if !$0 { comingSoon = nil } })) {
            Button("知道了", role: .cancel) { comingSoon = nil }
        } message: {
            Text(comingSoon ?? "")
        }
    }

    private func createOption(title: String, subtitle: String, background: Color, symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 4) {
                Image(systemName: symbol)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Theme.ink)
                Text(title)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink)
                Text(subtitle)
                    .font(.system(size: 10, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.75))
                    .multilineTextAlignment(.leading)
                    .lineLimit(3)
            }
            .padding(10)
            .frame(maxWidth: .infinity, minHeight: 96, alignment: .topLeading)
            .background(RoundedRectangle(cornerRadius: 16).fill(background))
        }
        .buttonStyle(.plain)
    }

    private func myStoryRow(_ story: Story) -> some View {
        HStack(spacing: 10) {
            FillImage(name: story.coverAsset)
                .frame(width: 48, height: 48)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 2) {
                Text(story.title)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                Text("\(story.sortedPages.count) 页 · \(story.category) · \(story.status == .draft ? "草稿" : "已发布")")
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(Theme.ink2)
            }
            Spacer()
            TagBadge(text: story.status == .draft ? "草稿" : "已发布",
                     background: story.status == .draft ? Theme.orangeSoft : Theme.blueSoft,
                     foreground: story.status == .draft ? Theme.orangeInk : Theme.ink)
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line, lineWidth: 1))
    }

    private func delete(_ story: Story) {
        let allProgress = (try? context.fetch(FetchDescriptor<PlaybackProgress>())) ?? []
        for p in allProgress where p.storyID == story.id {
            context.delete(p)
        }
        // 一并清理这个故事的录音文件与 AudioAsset
        let allAssets = (try? context.fetch(FetchDescriptor<AudioAsset>())) ?? []
        let pageIDs = Set(story.sortedPages.map(\.id))
        for asset in allAssets where pageIDs.contains(asset.pageID) {
            VoiceFiles.deleteFile(filePath: asset.filePath)
            context.delete(asset)
        }
        context.delete(story)
        try? context.save()
    }
}
