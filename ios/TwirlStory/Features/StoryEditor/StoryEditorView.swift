import SwiftUI
import SwiftData

struct DraftPage: Identifiable {
    let id = UUID()
    var text: String = ""
    var image: String = "story-bear"
}

/// 从编辑器跳进录音室的路由（进入前故事必须已保存，录音要挂在 pageID 上）
struct StudioRoute: Identifiable {
    let id = UUID()
    let narrator: VoiceProfile
    let story: Story
}

/// 故事编辑器 6 步：资料 → 页面 → 角色 → 插画 → 声音 → 预览保存
struct StoryEditorView: View {
    let editing: Story?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \StoryCharacter.sortIndex) private var characters: [StoryCharacter]
    @Query private var allStories: [Story]
    @Query(sort: \VoiceProfile.createdAt) private var voices: [VoiceProfile]
    @Query private var assets: [AudioAsset]
    @Query private var settingsList: [AppSettings]

    @State private var step = 1
    @State private var title = ""
    @State private var ageRange = "1-2"
    @State private var category = "生活"
    @State private var pages: [DraftPage] = [DraftPage()]
    @State private var selectedChars: Set<String> = []
    @State private var errorMessage: String?
    @State private var loaded = false
    @State private var savedStory: Story?
    @State private var studioRoute: StudioRoute?
    @State private var personalVoiceProfile: VoiceProfile?
    @StateObject private var speech = SpeechService()
    @StateObject private var previewAudio = AudioPlayerService()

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
            .onDisappear {
                speech.stop()
                previewAudio.stop()
            }
            .alert("还差一点", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
                Button("好的", role: .cancel) { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
            .sheet(item: $studioRoute) { route in
                RecordingStudioView(narrator: route.narrator, initialStory: route.story)
            }
            .sheet(item: $personalVoiceProfile) { profile in
                PersonalVoiceView(profile: profile)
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
                Button("保存草稿") { finishSave(status: .draft) }
                    .buttonStyle(GhostButtonStyle())
                Button("保存并发布") { finishSave(status: .published) }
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

    private var recordVoices: [VoiceProfile] { voices.filter { $0.type == .record } }
    private var personalVoices: [VoiceProfile] { voices.filter { $0.type == .personal } }

    private var draftCleanPages: [DraftPage] {
        pages.filter { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    private var stepVoice: some View {
        VStack(alignment: .leading, spacing: 10) {
            stepTitle("5 添加声音", "给这个故事配上家人的声音")

            voiceRow(symbol: "speaker.wave.2.fill",
                     title: "系统朗读",
                     subtitle: "默认声音 · 没有录音的页面自动使用",
                     badge: "默认",
                     enabled: true,
                     action: nil)

            ForEach(recordVoices) { profile in
                recordVoiceRow(profile)
            }

            ForEach(personalVoices) { profile in
                voiceRow(symbol: "person.wave.2.fill",
                         title: "\(profile.name) · 个人声音",
                         subtitle: personalSubtitle(profile),
                         badge: profile.personalVoiceReady ? "可用" : "待设置",
                         enabled: true,
                         action: { personalVoiceProfile = profile })
            }

            Text("播放时每一页按「本人录音 → 个人声音 → 系统朗读」自动匹配。点讲述人名字进入录音室逐页录制；未录制的页面会自动用后面的声音补上。")
                .font(.system(size: 11, design: .rounded))
                .foregroundStyle(Theme.ink2)
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 14).fill(Theme.chipBg))
        }
    }

    private func recordVoiceRow(_ profile: VoiceProfile) -> some View {
        let total = max(draftCleanPages.count, (editing ?? savedStory)?.sortedPages.count ?? 0)
        let currentStory = editing ?? savedStory
        let done: Int
        if let story = currentStory {
            done = VoiceMatch.recordedPageCount(voiceID: profile.id, story: story, assets: assets)
        } else {
            done = 0
        }
        let subtitle: String
        if currentStory != nil {
            subtitle = "已录 \(done) / \(total) 页 · 点按进入录音室"
        } else {
            subtitle = "先保存草稿，即可进入录音室逐页录制"
        }
        return voiceRow(symbol: "mic.fill",
                        title: "\(profile.name) · 逐页录音",
                        subtitle: subtitle,
                        badge: currentStory != nil && total > 0 && done >= total ? "已录完" : (currentStory != nil && done > 0 ? "录了 \(done) 页" : "可录制"),
                        enabled: true,
                        action: { openStudio(profile) })
    }

    private func personalSubtitle(_ profile: VoiceProfile) -> String {
        if profile.personalVoiceReady, let voice = PersonalVoiceService.voice(for: profile) {
            return "\(voice.name) · 未录的页面用这个声音朗读"
        }
        return "未开启 · 点按去授权和选择声音"
    }

    private func openStudio(_ profile: VoiceProfile) {
        let target: Story?
        if let existing = editing {
            target = existing
        } else if let saved = savedStory {
            target = saved
        } else {
            target = save(status: .draft)
        }
        if let target {
            studioRoute = StudioRoute(narrator: profile, story: target)
        }
    }

    private func voiceRow(symbol: String, title: String, subtitle: String, badge: String, enabled: Bool, action: (() -> Void)?) -> some View {
        let content = HStack(spacing: 10) {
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
            if action != nil {
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.ink2)
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(enabled ? Theme.deep : Theme.line, lineWidth: enabled ? 1.5 : 1))
        .opacity(enabled ? 1 : 0.7)

        if let action {
            return AnyView(Button(action: action) { content }.buttonStyle(.plain))
        }
        return AnyView(content)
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
                    playPreview(text: firstText)
                } label: {
                    Label("试听第一页 · 用上次的讲述人", systemImage: "play.circle.fill")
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

    /// 保存后关闭编辑器（录音室入口用的 save 不关闭，方便直接跳转）
    private func finishSave(status: StoryStatus) {
        if save(status: status) != nil {
            dismiss()
        }
    }

    /// 试听：模拟播放时的匹配顺序（录音 → 个人声音 → 系统朗读）
    private func playPreview(text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        previewAudio.stop()
        speech.stop()
        let narrator = VoiceMatch.narrator(id: settingsList.first?.lastNarratorID, profiles: voices)
        if let narrator,
           let story = editing ?? savedStory,
           let page = story.sortedPages.first,
           let asset = VoiceMatch.recordedAsset(pageID: page.id, voiceID: narrator.id, assets: assets) {
            previewAudio.play(filePath: asset.filePath, rate: 1.0)
            return
        }
        if let narrator, narrator.type == .personal, let voice = PersonalVoiceService.voice(for: narrator) {
            speech.speak(trimmed, speed: 1.0, voice: voice, personalVoice: true)
            return
        }
        speech.speak(trimmed, speed: 1.0)
    }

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

    /// 保存故事；返回保存后的故事（用于「保存草稿并录音」直接跳转录音室）
    @discardableResult
    private func save(status: StoryStatus) -> Story? {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanPages = pages.filter { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        guard !cleanTitle.isEmpty else {
            step = 1
            errorMessage = "请先填写故事标题。"
            return nil
        }
        guard !cleanPages.isEmpty else {
            step = 2
            errorMessage = "至少需要一页文字。"
            return nil
        }
        let chars = Array(selectedChars)

        let story: Story
        if let existing = editing ?? savedStory {
            story = existing
            existing.title = cleanTitle
            existing.category = category
            existing.ageRange = ageRange
            existing.coverAsset = cleanPages[0].image
            existing.statusRaw = status.rawValue
            existing.characterIDs = chars
            reconcilePages(story: existing, drafts: cleanPages, characterIDs: chars)
        } else {
            let nextIndex = (allStories.map(\.sortIndex).max() ?? 0) + 1
            let newStory = Story(title: cleanTitle,
                                 category: category,
                                 ageRange: ageRange,
                                 coverAsset: cleanPages[0].image,
                                 sourceRaw: StorySource.handwritten.rawValue,
                                 statusRaw: status.rawValue,
                                 characterIDs: chars,
                                 sortIndex: nextIndex)
            context.insert(newStory)
            for (i, dp) in cleanPages.enumerated() {
                let page = StoryPage(pageIndex: i,
                                     text: dp.text.trimmingCharacters(in: .whitespacesAndNewlines),
                                     imageAsset: dp.image,
                                     characterIDs: chars)
                page.story = newStory
                context.insert(page)
            }
            savedStory = newStory
            story = newStory
        }
        try? context.save()
        return story
    }

    /// 编辑已有故事时按页码原地更新，保留 pageID：
    /// 已有的录音（AudioAsset.pageID）不会失效；末尾被删除的页连同其录音一并清理。
    private func reconcilePages(story: Story, drafts: [DraftPage], characterIDs: [String]) {
        let existing = story.sortedPages
        let allAssets = (try? context.fetch(FetchDescriptor<AudioAsset>())) ?? []
        for (i, dp) in drafts.enumerated() {
            let text = dp.text.trimmingCharacters(in: .whitespacesAndNewlines)
            if i < existing.count {
                let page = existing[i]
                page.pageIndex = i
                page.text = text
                page.imageAsset = dp.image
                page.characterIDs = characterIDs
            } else {
                let page = StoryPage(pageIndex: i,
                                     text: text,
                                     imageAsset: dp.image,
                                     characterIDs: characterIDs)
                page.story = story
                context.insert(page)
            }
        }
        if existing.count > drafts.count {
            for page in existing[drafts.count...] {
                for asset in allAssets where asset.pageID == page.id {
                    VoiceFiles.deleteFile(filePath: asset.filePath)
                    context.delete(asset)
                }
                context.delete(page)
            }
        }
    }
}
