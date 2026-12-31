import SwiftUI
import SwiftData

struct DraftPage: Identifiable {
    let id = UUID()
    var text: String = ""
    var image: String = "story-bear"
}

/// 故事编辑器 6 步：资料 → 页面 → 角色 → 插画 → 声音 → 预览保存
struct StoryEditorView: View {
    let editing: Story?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \StoryCharacter.sortIndex) private var characters: [StoryCharacter]
    @Query private var allStories: [Story]

    @State private var step = 1
    @State private var title = ""
    @State private var ageRange = "1-2"
    @State private var category = "生活"
    @State private var pages: [DraftPage] = [DraftPage()]
    @State private var selectedChars: Set<String> = []
    @State private var errorMessage: String?
    @State private var loaded = false
    @StateObject private var speech = SpeechService()

    private let ages: [LabeledOption] = [
        LabeledOption(id: "0-1", label: "0–1 岁"),
        LabeledOption(id: "1-2", label: "1–2 岁"),
        LabeledOption(id: "2-3", label: "2–3 岁")
    ]
    private let categories = ["生活", "睡前", "认知", "动物", "冒险"]
    private let illustrations: [LabeledOption] = [
        LabeledOption(id: "story-bear", label: "小熊与蝴蝶"),
        LabeledOption(id: "story-duck", label: "小鸭子池塘"),
        LabeledOption(id: "story-moon", label: "晚安小床"),
        LabeledOption(id: "story-rainbow", label: "彩虹"),
        LabeledOption(id: "story-fox", label: "小狐狸花园")
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        stepIndicator
                        switch step {
                        case 1: stepBasics
                        case 2: stepPages
                        case 3: stepCharacters
                        case 4: stepIllustrations
                        case 5: stepVoice
                        default: stepPreview
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 10)
                    .padding(.bottom, 20)
                }
                footer
            }
            .background(Theme.screen.ignoresSafeArea())
            .navigationTitle("故事编辑器")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
            .onAppear(perform: loadIfNeeded)
            .onDisappear { speech.stop() }
            .alert("还差一点", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
                Button("好的", role: .cancel) { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    // MARK: - 骨架

    private var stepIndicator: some View {
        HStack(spacing: 5) {
            ForEach(1...6, id: \.self) { i in
                Capsule()
                    .fill(i <= step ? Theme.deep : Theme.chipBg)
                    .frame(height: 4)
            }
        }
    }

    private var footer: some View {
        HStack(spacing: 10) {
            if step > 1 {
                Button("上一步") {
                    if step > 1 { step -= 1 }
                }
                .buttonStyle(GhostButtonStyle())
            }
            if step < 6 {
                Button("下一步") {
                    if step < 6 { step += 1 }
                }
                .buttonStyle(PrimaryButtonStyle())
            } else {
                Button("保存草稿") { save(status: .draft) }
                    .buttonStyle(GhostButtonStyle())
                Button("保存并发布") { save(status: .published) }
                    .buttonStyle(PrimaryButtonStyle())
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .background(Theme.screen)
    }

    private func stepTitle(_ text: String, _ subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(text)
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.ink)
            Text(subtitle)
                .font(.system(size: 11, design: .rounded))
                .foregroundStyle(Theme.ink2)
        }
    }

    // MARK: - 第 1 步：故事资料

    private var stepBasics: some View {
        VStack(alignment: .leading, spacing: 12) {
            stepTitle("1 填写故事资料", "标题、年龄、故事类型")
            VStack(alignment: .leading, spacing: 4) {
                Text("标题")
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(Theme.ink2)
                TextField("给故事起个名字", text: $title)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.ink)
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 14).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line, lineWidth: 1))

            Text("适合年龄")
                .font(.system(size: 12, design: .rounded))
                .foregroundStyle(Theme.ink2)
            HStack(spacing: 8) {
                ForEach(ages) { option in
                    Button { ageRange = option.id } label: {
                        ChipLabel(title: option.label, isOn: ageRange == option.id)
                    }
                    .buttonStyle(.plain)
                }
            }

            Text("故事类型")
                .font(.system(size: 12, design: .rounded))
                .foregroundStyle(Theme.ink2)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 62), spacing: 8, alignment: .leading)], alignment: .leading, spacing: 8) {
                ForEach(categories, id: \.self) { item in
                    Button { category = item } label: {
                        ChipLabel(title: item, isOn: category == item)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - 第 2 步：故事页面

    private var stepPages: some View {
        VStack(alignment: .leading, spacing: 10) {
            stepTitle("2 创建故事页面", "每页只讲一个小情节，一两句话")
            ForEach(pages.indices, id: \.self) { i in
                HStack(alignment: .top, spacing: 8) {
                    Text("\(i + 1)")
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(Theme.deep))
                    TextField("这一页写一句话", text: $pages[i].text, axis: .vertical)
                        .font(.system(size: 14, design: .rounded))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1...3)
                    if pages.count > 1 {
                        Button {
                            pages.remove(at: i)
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 14))
                                .foregroundStyle(Theme.redDeep)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 14).fill(Color.white))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line, lineWidth: 1))
            }
            Button {
                pages.append(DraftPage(text: "", image: pages.last?.image ?? "story-bear"))
            } label: {
                Text("+ 添加一页")
            }
            .buttonStyle(GhostButtonStyle())
        }
    }

    // MARK: - 第 3 步：角色

    private var stepCharacters: some View {
        VStack(alignment: .leading, spacing: 10) {
            stepTitle("3 选择角色", "角色与故事分离，可重复使用、自由组合")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                ForEach(characters) { c in
                    let on = selectedChars.contains(c.id)
                    Button {
                        if on { selectedChars.remove(c.id) } else { selectedChars.insert(c.id) }
                    } label: {
                        VStack(spacing: 4) {
                            FillImage(name: c.assetName)
                                .frame(width: 72, height: 72)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
                            Text(c.name)
                                .font(.system(size: 12, weight: on ? .bold : .regular, design: .rounded))
                                .foregroundStyle(Theme.ink)
                        }
                        .padding(6)
                        .frame(maxWidth: .infinity)
                        .background(RoundedRectangle(cornerRadius: 14).fill(on ? Theme.blueTint : Color.white))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(on ? Theme.deep : Theme.line, lineWidth: on ? 2 : 1))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - 第 4 步：插画

    private var stepIllustrations: some View {
        VStack(alignment: .leading, spacing: 12) {
            stepTitle("4 选择插画", "每页选一张预设插画")
            ForEach(pages.indices, id: \.self) { i in
                VStack(alignment: .leading, spacing: 6) {
                    Text("第 \(i + 1) 页插画")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.ink2)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(illustrations) { item in
                                let on = pages[i].image == item.id
                                Button {
                                    pages[i].image = item.id
                                } label: {
                                    VStack(spacing: 3) {
                                        FillImage(name: item.id)
                                            .frame(width: 70, height: 52)
                                            .clipShape(RoundedRectangle(cornerRadius: 10))
                                        Text(item.label)
                                            .font(.system(size: 10, design: .rounded))
                                            .foregroundStyle(Theme.ink2)
                                    }
                                    .padding(4)
                                    .background(RoundedRectangle(cornerRadius: 12).fill(on ? Theme.blueTint : Color.white))
                                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(on ? Theme.deep : Theme.line, lineWidth: on ? 2 : 1))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - 第 5 步：声音

    private var stepVoice: some View {
        VStack(alignment: .leading, spacing: 10) {
            stepTitle("5 添加声音", "选择真实录音、个人声音或系统朗读")
            voiceRow(symbol: "speaker.wave.2.fill", title: "系统朗读", subtitle: "阶段 1 可用：用系统语音朗读每一页文字", badge: "当前", enabled: true)
            voiceRow(symbol: "mic.fill", title: "爸爸妈妈的逐页录音", subtitle: "阶段 2 开放：逐页录音、试听、重录", badge: "阶段 2", enabled: false)
            voiceRow(symbol: "person.wave.2.fill", title: "苹果「个人声音」", subtitle: "阶段 2 开放：在系统设置里创建后，由本机朗读所有故事", badge: "阶段 2", enabled: false)
            Text("现在先用系统朗读；阶段 2 加上家人的声音后，每一页会按「本人录音 → 个人声音 → 系统朗读」自动匹配。")
                .font(.system(size: 11, design: .rounded))
                .foregroundStyle(Theme.ink2)
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 14).fill(Theme.chipBg))
        }
    }

    private func voiceRow(symbol: String, title: String, subtitle: String, badge: String, enabled: Bool) -> some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(enabled ? Theme.deep : Theme.ink2)
                .frame(width: 34, height: 34)
                .background(Circle().fill(enabled ? Theme.blueSoft : Theme.chipBg))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink)
                Text(subtitle)
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(Theme.ink2)
            }
            Spacer()
            TagBadge(text: badge, background: enabled ? Theme.blueSoft : Theme.chipBg, foreground: enabled ? Theme.ink : Theme.ink2)
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(enabled ? Theme.deep : Theme.line, lineWidth: enabled ? 1.5 : 1))
        .opacity(enabled ? 1 : 0.7)
    }

    // MARK: - 第 6 步：预览和保存

    private var stepPreview: some View {
        let cleanPages = pages.filter { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        let firstText = cleanPages.first?.text ?? ""
        let firstImage = cleanPages.first?.image ?? "story-bear"
        return VStack(alignment: .leading, spacing: 12) {
            stepTitle("6 预览和保存", "从头播放，检查文字、画面和声音是否同步")
            VStack(alignment: .leading, spacing: 8) {
                FillImage(name: firstImage)
                    .frame(height: 110)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                Text("第 1 页 / 共 \(max(1, cleanPages.count)) 页")
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(Theme.ink2)
                Text(firstText.isEmpty ? "（还没有填写文字）" : firstText)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink)
                Button {
                    speech.speak(firstText, speed: 1.0)
                } label: {
                    Label("试听当前页", systemImage: "play.circle.fill")
                }
                .buttonStyle(GhostButtonStyle())
                .disabled(firstText.isEmpty)
                .opacity(firstText.isEmpty ? 0.5 : 1)
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 16).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line, lineWidth: 1))
            Text("检查无误后保存。保存草稿不会发布给宝宝；保存并发布后进入故事库。")
                .font(.system(size: 11, design: .rounded))
                .foregroundStyle(Theme.ink2)
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 14).fill(Theme.chipBg))
        }
    }

    // MARK: - 数据

    private func loadIfNeeded() {
        guard !loaded else { return }
        loaded = true
        guard let story = editing else { return }
        title = story.title
        ageRange = story.ageRange
        category = story.category
        selectedChars = Set(story.characterIDs)
        let existing = story.sortedPages
        if !existing.isEmpty {
            pages = existing.map { DraftPage(text: $0.text, image: $0.imageAsset) }
        }
    }

    private func save(status: StoryStatus) {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanPages = pages.filter { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        guard !cleanTitle.isEmpty else {
            step = 1
            errorMessage = "请先填写故事标题。"
            return
        }
        guard !cleanPages.isEmpty else {
            step = 2
            errorMessage = "至少需要一页文字。"
            return
        }
        let chars = Array(selectedChars)

        if let story = editing {
            story.title = cleanTitle
            story.category = category
            story.ageRange = ageRange
            story.coverAsset = cleanPages[0].image
            story.statusRaw = status.rawValue
            story.characterIDs = chars
            for page in story.pages { context.delete(page) }
            story.pages = []
            for (i, dp) in cleanPages.enumerated() {
                let page = StoryPage(pageIndex: i,
                                     text: dp.text.trimmingCharacters(in: .whitespacesAndNewlines),
                                     imageAsset: dp.image,
                                     characterIDs: chars)
                page.story = story
                context.insert(page)
            }
        } else {
            let nextIndex = (allStories.map(\.sortIndex).max() ?? 0) + 1
            let story = Story(title: cleanTitle,
                              category: category,
                              ageRange: ageRange,
                              coverAsset: cleanPages[0].image,
                              sourceRaw: StorySource.handwritten.rawValue,
                              statusRaw: status.rawValue,
                              characterIDs: chars,
                              sortIndex: nextIndex)
            context.insert(story)
            for (i, dp) in cleanPages.enumerated() {
                let page = StoryPage(pageIndex: i,
                                     text: dp.text.trimmingCharacters(in: .whitespacesAndNewlines),
                                     imageAsset: dp.image,
                                     characterIDs: chars)
                page.story = story
                context.insert(page)
            }
        }
        try? context.save()
        dismiss()
    }
}
