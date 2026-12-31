import SwiftUI
import SwiftData

/// 家庭声音库：讲述人管理（阶段 2）。
/// 声音跟着讲述人走：一位讲述人 = 一套声音（逐页录音 / 个人声音），
/// 播放任何故事时按「本人录音 → 个人声音 → 系统朗读」自动匹配。
struct VoiceLibraryView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \VoiceProfile.createdAt) private var profiles: [VoiceProfile]
    @Query private var assets: [AudioAsset]
    @Query private var allStories: [Story]

    @State private var detailProfile: VoiceProfile?
    @State private var newName = ""
    @State private var confirmDelete: VoiceProfile?

    private let avatarPalette = ["#F2614B", "#0F76A6", "#F8A04A", "#9B7FD4", "#3E9C6B", "#D92D36"]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    matchExplain
                    narratorList
                    addRow
                    privacyNote
                }
                .padding(.horizontal, 18)
                .padding(.top, 6)
                .padding(.bottom, 24)
            }
            .background(Theme.cream.ignoresSafeArea())
            .navigationTitle("家庭声音库")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
            .sheet(item: $detailProfile) { profile in
                VoiceProfileDetailView(profile: profile, avatarPalette: avatarPalette)
            }
            .confirmationDialog("删除 \(confirmDelete?.name ?? "")？其全部录音会一并删除。",
                                isPresented: Binding(get: { confirmDelete != nil },
                                                     set: { if !$0 { confirmDelete = nil } }),
                                titleVisibility: .visible) {
                Button("删除讲述人", role: .destructive) {
                    if let profile = confirmDelete {
                        VoiceMatch.deleteNarrator(profile, assets: assets, context: context)
                        if settings?.lastNarratorID == profile.id {
                            settings?.lastNarratorID = nil
                        }
                        try? context.save()
                    }
                    confirmDelete = nil
                }
                Button("保留", role: .cancel) { confirmDelete = nil }
            }
        }
    }

    private var settings: AppSettings? {
        (try? context.fetch(FetchDescriptor<AppSettings>()))?.first
    }

    // MARK: - 说明卡

    private var matchExplain: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("宝宝听到的每一页，都会按这个顺序找声音")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.ink)
            HStack(spacing: 6) {
                matchStep("1", "本人录音", Theme.redDeep)
                Image(systemName: "arrow.right").font(.system(size: 10, weight: .bold)).foregroundStyle(Theme.ink2)
                matchStep("2", "个人声音", Theme.deep)
                Image(systemName: "arrow.right").font(.system(size: 10, weight: .bold)).foregroundStyle(Theme.ink2)
                matchStep("3", "系统朗读", Theme.neutralAvatar)
            }
            Text("没录到的页面自动用后面的声音补上，换讲述人不用重录整本故事。")
                .font(.system(size: 11, design: .rounded))
                .foregroundStyle(Theme.ink2)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.line, lineWidth: 1))
    }

    private func matchStep(_ index: String, _ title: String, _ color: Color) -> some View {
        HStack(spacing: 5) {
            Text(index)
                .font(.system(size: 10, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .frame(width: 16, height: 16)
                .background(Circle().fill(color))
            Text(title)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.ink)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(Capsule().fill(Theme.chipBg))
    }

    // MARK: - 讲述人列表

    private var narratorList: some View {
        VStack(spacing: 8) {
            ForEach(profiles) { profile in
                Button { detailProfile = profile } label: {
                    narratorRow(profile)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func narratorRow(_ profile: VoiceProfile) -> some View {
        HStack(spacing: 10) {
            Text(String(profile.name.prefix(1)))
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(Circle().fill(Color(hexString: profile.colorHex)))
            VStack(alignment: .leading, spacing: 2) {
                Text(profile.name)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink)
                Text(subtitle(for: profile))
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(Theme.ink2)
            }
            Spacer()
            statusBadge(for: profile)
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.ink2)
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line, lineWidth: 1))
    }

    private func subtitle(for profile: VoiceProfile) -> String {
        switch profile.type {
        case .record:
            let count = VoiceMatch.recordedPageCount(voiceID: profile.id, assets: assets)
            return count > 0 ? "逐页录音 · 已录 \(count) 页" : "逐页录音 · 还没有录音"
        case .personal:
            if PersonalVoiceService.currentStatus == .authorized {
                if let voice = PersonalVoiceService.voice(for: profile) {
                    return "个人声音 · \(voice.name)"
                }
                return "个人声音 · 已授权，去选择声音"
            }
            return "个人声音 · 未开启，需要授权"
        case .system:
            return "系统朗读"
        }
    }

    @ViewBuilder
    private func statusBadge(for profile: VoiceProfile) -> some View {
        switch profile.type {
        case .record:
            let count = VoiceMatch.recordedPageCount(voiceID: profile.id, assets: assets)
            if count > 0 {
                TagBadge(text: "已录 \(count) 页", background: Theme.greenSoft, foreground: Theme.greenInk)
            }
        case .personal:
            if profile.personalVoiceReady {
                TagBadge(text: "可用", background: Theme.greenSoft, foreground: Theme.greenInk)
            } else {
                TagBadge(text: "待设置", background: Theme.orangeSoft, foreground: Theme.orangeInk)
            }
        case .system:
            EmptyView()
        }
    }

    // MARK: - 添加讲述人

    private var addRow: some View {
        HStack(spacing: 8) {
            Image(systemName: "person.badge.plus")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.deep)
            TextField("添加讲述人，如：奶奶、爷爷", text: $newName)
                .font(.system(size: 14, design: .rounded))
                .foregroundStyle(Theme.ink)
            Button("添加") { addNarrator() }
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(Capsule().fill(newName.trimmingCharacters(in: .whitespaces).isEmpty ? Theme.neutralAvatar : Theme.deep))
                .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line, lineWidth: 1))
    }

    private func addNarrator() {
        let name = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        let color = avatarPalette[profiles.count % avatarPalette.count]
        context.insert(VoiceProfile(name: name, typeRaw: VoiceType.record.rawValue, colorHex: color))
        newName = ""
        try? context.save()
    }

    private var privacyNote: some View {
        Text("只录家长本人的声音，录音保存在本机；个人声音由苹果在本机生成与合成，录音不会离开设备。删除讲述人会同时删除其全部录音。")
            .font(.system(size: 11, design: .rounded))
            .foregroundStyle(Theme.ink2)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 14).fill(Theme.chipBg))
    }
}

// MARK: - 讲述人详情

struct VoiceProfileDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query private var assets: [AudioAsset]
    @Query(sort: \Story.sortIndex) private var allStories: [Story]

    @Bindable var profile: VoiceProfile
    var avatarPalette: [String]

    @State private var showStudio = false
    @State private var showPersonalVoice = false
    @State private var showDeleteConfirm = false

    init(profile: VoiceProfile, avatarPalette: [String]) {
        _profile = Bindable(profile)
        self.avatarPalette = avatarPalette
    }

    private var recordedTotal: Int {
        VoiceMatch.recordedPageCount(voiceID: profile.id, assets: assets)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    header
                    if profile.type == .record {
                        recordStats
                        storyBreakdown
                        Button {
                            showStudio = true
                        } label: {
                            Label("打开录音室 · 逐页录制", systemImage: "mic.fill")
                        }
                        .buttonStyle(PrimaryButtonStyle())
                    } else {
                        personalIntro
                        Button {
                            showPersonalVoice = true
                        } label: {
                            Label("设置个人声音", systemImage: "person.wave.2.fill")
                        }
                        .buttonStyle(PrimaryButtonStyle())
                    }
                    Button(role: .destructive) {
                        showDeleteConfirm = true
                    } label: {
                        Label("删除讲述人", systemImage: "trash")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.redDeep)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Capsule().fill(Color.white))
                            .overlay(Capsule().stroke(Theme.redDeep.opacity(0.5), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 18)
                .padding(.top, 6)
                .padding(.bottom, 24)
            }
            .background(Theme.cream.ignoresSafeArea())
            .navigationTitle(profile.name)
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showStudio) {
                RecordingStudioView(narrator: profile, initialStory: nil)
            }
            .sheet(isPresented: $showPersonalVoice) {
                PersonalVoiceView(profile: profile)
            }
            .confirmationDialog("删除 \(profile.name)？其全部录音会一并删除。", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
                Button("删除讲述人", role: .destructive) {
                    VoiceMatch.deleteNarrator(profile, assets: assets, context: context)
                    dismiss()
                }
                Button("保留", role: .cancel) {}
            }
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Text(String(profile.name.prefix(1)))
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .frame(width: 52, height: 52)
                .background(Circle().fill(Color(hexString: profile.colorHex)))
            VStack(alignment: .leading, spacing: 3) {
                TextField("讲述人称呼", text: $profile.name)
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink)
                Text(profile.type == .record ? "逐页真实录音" : "苹果个人声音 · 本机合成")
                    .font(.system(size: 12, design: .rounded))
                    .foregroundStyle(Theme.ink2)
            }
            Spacer()
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 18).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.line, lineWidth: 1))
        .onChange(of: profile.name) { _, _ in try? context.save() }
    }

    private var recordStats: some View {
        HStack(spacing: 10) {
            statCell(value: "\(recordedTotal)", label: "已录页面")
            statCell(value: "\(storiesWithRecording)", label: "涉及故事")
            statCell(value: "\(allStories.count)", label: "全部故事")
        }
    }

    private var storiesWithRecording: Int {
        allStories.filter { story in
            VoiceMatch.recordedPageCount(voiceID: profile.id, story: story, assets: assets) > 0
        }.count
    }

    private func statCell(value: String, label: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 17, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.ink)
            Text(label)
                .font(.system(size: 11, design: .rounded))
                .foregroundStyle(Theme.ink2)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line, lineWidth: 1))
    }

    private var storyBreakdown: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("按故事查看")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.ink)
            let stories = allStories.filter { !$0.sortedPages.isEmpty }
            if stories.isEmpty {
                Text("还没有故事，先去创作一个吧。")
                    .font(.system(size: 12, design: .rounded))
                    .foregroundStyle(Theme.ink2)
            } else {
                ForEach(stories) { story in
                    let done = VoiceMatch.recordedPageCount(voiceID: profile.id, story: story, assets: assets)
                    let total = story.sortedPages.count
                    HStack(spacing: 8) {
                        FillImage(name: story.coverAsset)
                            .frame(width: 34, height: 34)
                            .clipShape(RoundedRectangle(cornerRadius: 9))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(story.title)
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundStyle(Theme.ink)
                                .lineLimit(1)
                            Text("\(done) / \(total) 页")
                                .font(.system(size: 11, design: .rounded))
                                .foregroundStyle(Theme.ink2)
                        }
                        Spacer()
                        if done == total {
                            TagBadge(text: "已录完", background: Theme.greenSoft, foreground: Theme.greenInk)
                        } else if done > 0 {
                            TagBadge(text: "录了 \(done) 页", background: Theme.blueSoft, foreground: Theme.ink)
                        } else {
                            TagBadge(text: "未录", background: Theme.chipBg, foreground: Theme.ink2)
                        }
                    }
                    .padding(8)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))
                }
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 18).fill(Theme.chipBg))
    }

    private var personalIntro: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("个人声音 · 本机合成")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.ink)
            Text("家长在系统 设置 → 辅助功能 → 个人声音 里创建声音后，这里授权并选择，即可用这个声音朗读所有故事文字。录音与合成都发生在设备上，不会上传。")
                .font(.system(size: 11, design: .rounded))
                .foregroundStyle(Theme.ink2)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14).fill(Theme.chipBg))
    }
}
