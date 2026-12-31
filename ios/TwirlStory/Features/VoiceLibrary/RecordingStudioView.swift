import SwiftUI
import SwiftData

/// 录音室（阶段 2）：选故事 → 逐页录音 → 试听 / 重录 / 保存。
/// 保存后 AudioAsset(pageID × voiceID) 落库，播放时优先于个人声音与系统朗读。
struct RecordingStudioView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Story.sortIndex) private var allStories: [Story]
    @Query private var assets: [AudioAsset]

    let narrator: VoiceProfile
    var initialStory: Story?

    @State private var story: Story?
    @State private var selectedPage: StoryPage?
    @State private var lastTake: (url: URL, duration: Double)?
    @State private var savedFlash = false
    @State private var permissionAlert = false
    @StateObject private var recorder = AudioRecorderService()
    @StateObject private var player = AudioPlayerService()

    var body: some View {
        NavigationStack {
            Group {
                if narrator.type != .record {
                    unsupportedView
                } else if let story {
                    pageList(story)
                } else {
                    storyPicker
                }
            }
            .background(Theme.cream.ignoresSafeArea())
            .navigationTitle("录音室 · \(narrator.name)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") {
                        cleanup()
                        dismiss()
                    }
                }
            }
            .onAppear {
                if story == nil { story = initialStory }
            }
            .onDisappear(perform: cleanup)
            .alert("无法使用麦克风", isPresented: $permissionAlert) {
                Button("好的", role: .cancel) {}
            } message: {
                Text("请在 系统设置 → Twirl Story → 麦克风 中允许访问，然后回来继续录音。")
            }
        }
    }

    private func cleanup() {
        recorder.cancelRecording()
        player.stop()
        discardTake()
        selectedPage = nil
    }

    /// 丢弃未保存的试录文件
    private func discardTake() {
        if let take = lastTake {
            try? FileManager.default.removeItem(at: take.url)
        }
        lastTake = nil
    }

    // MARK: - 选故事

    private var storyPicker: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text("选择要录制的故事")
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.ink)
                Text("草稿和已发布的故事都可以录。")
                    .font(.system(size: 12, design: .rounded))
                    .foregroundStyle(Theme.ink2)

                let stories = allStories.filter { !$0.sortedPages.isEmpty }
                if stories.isEmpty {
                    Text("还没有故事，先去「创作」写一个，再回来录音。")
                        .font(.system(size: 13, design: .rounded))
                        .foregroundStyle(Theme.ink2)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 28)
                } else {
                    ForEach(stories) { story in
                        Button {
                            self.story = story
                            selectedPage = nil
                            lastTake = nil
                        } label: {
                            storyRow(story)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 6)
            .padding(.bottom, 24)
        }
    }

    private func storyRow(_ story: Story) -> some View {
        let total = story.sortedPages.count
        let done = VoiceMatch.recordedPageCount(voiceID: narrator.id, story: story, assets: assets)
        return HStack(spacing: 10) {
            FillImage(name: story.coverAsset)
                .frame(width: 46, height: 46)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 2) {
                Text(story.title)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                Text("\(total) 页 · \(story.category)\(story.status == .draft ? " · 草稿" : "")")
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(Theme.ink2)
            }
            Spacer()
            TagBadge(text: "已录 \(done) / \(total)",
                     background: done == total ? Theme.greenSoft : Theme.blueSoft,
                     foreground: done == total ? Theme.greenInk : Theme.ink)
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line, lineWidth: 1))
    }

    // MARK: - 逐页列表

    private func pageList(_ story: Story) -> some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    storyHeader(story)
                    ForEach(story.sortedPages, id: \.id) { page in
                        pageRow(page)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 6)
                .padding(.bottom, 14)
            }
            if let page = selectedPage {
                recordPanel(page)
            }
        }
    }

    private func storyHeader(_ story: Story) -> some View {
        HStack(spacing: 10) {
            FillImage(name: story.coverAsset)
                .frame(width: 40, height: 40)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 1) {
                Text(story.title)
                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.ink)
                Text("已录 \(VoiceMatch.recordedPageCount(voiceID: narrator.id, story: story, assets: assets)) / \(story.sortedPages.count) 页")
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(Theme.ink2)
            }
            Spacer()
            Button("换一个故事") {
                cleanup()
                self.story = nil
            }
            .font(.system(size: 12, weight: .bold, design: .rounded))
            .foregroundStyle(Theme.deep)
            .buttonStyle(.plain)
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line, lineWidth: 1))
    }

    private func pageRow(_ page: StoryPage) -> some View {
        let asset = VoiceMatch.recordedAsset(pageID: page.id, voiceID: narrator.id, assets: assets)
        let isOn = selectedPage?.id == page.id
        return         Button {
            if selectedPage?.id != page.id {
                recorder.cancelRecording()
                player.stop()
                discardTake()
                selectedPage = page
            }
        } label: {
            HStack(spacing: 8) {
                Text("\(page.pageIndex + 1)")
                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(width: 24, height: 24)
                    .background(Circle().fill(asset != nil ? Theme.greenInk : Theme.neutralAvatar))
                Text(page.text)
                    .font(.system(size: 13, design: .rounded))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                Spacer()
                if asset != nil {
                    TagBadge(text: "已录", background: Theme.greenSoft, foreground: Theme.greenInk)
                } else {
                    TagBadge(text: "未录", background: Theme.chipBg, foreground: Theme.ink2)
                }
                Image(systemName: isOn ? "chevron.down" : "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Theme.ink2)
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 14).fill(isOn ? Theme.blueTint : Color.white))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(isOn ? Theme.deep : Theme.line, lineWidth: isOn ? 1.5 : 1))
        }
        .buttonStyle(.plain)
    }

    // MARK: - 录音面板

    @ViewBuilder
    private func recordPanel(_ page: StoryPage) -> some View {
        let savedAsset = VoiceMatch.recordedAsset(pageID: page.id, voiceID: narrator.id, assets: assets)
        VStack(alignment: .leading, spacing: 12) {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    Text("第 \(page.pageIndex + 1) 页，共 \(story?.sortedPages.count ?? 0) 页")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.deep)
                    Text(page.text)
                        .font(.system(size: 20, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.ink)
                        .lineSpacing(4)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxHeight: 120)

            HStack(spacing: 8) {
                waveform
                if recorder.isRecording {
                    Text(recorder.elapsed.voiceDurationText)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.redDeep)
                        .monospacedDigit()
                }
            }

            if recorder.isRecording {
                HStack {
                    Button("取消") {
                        recorder.cancelRecording()
                        lastTake = nil
                    }
                    .buttonStyle(GhostButtonStyle(tint: Theme.ink2))
                    Button {
                        finishRecording()
                    } label: {
                        Label("停止", systemImage: "stop.fill")
                    }
                    .buttonStyle(PrimaryButtonStyle(background: Theme.redDeep))
                }
            } else if lastTake != nil {
                HStack(spacing: 8) {
                    Button("重录") {
                        discardTake()
                        startRecording()
                    }
                    .buttonStyle(GhostButtonStyle())
                    Button {
                        player.stop()
                        if let take = lastTake {
                            player.play(url: take.url, rate: 1.0)
                        }
                    } label: {
                        Label(player.isPlaying ? "停止试听" : "试听", systemImage: player.isPlaying ? "stop.fill" : "play.fill")
                    }
                    .buttonStyle(GhostButtonStyle())
                    Button {
                        saveTake(page: page)
                    } label: {
                        Label("保存本页", systemImage: "checkmark")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                }
                Text("新录音 \(lastTake?.duration.voiceDurationText ?? "0:00") · 还未保存")
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(Theme.orangeInk)
            } else {
                if let asset = savedAsset {
                    HStack(spacing: 8) {
                        Button {
                            player.play(filePath: asset.filePath, rate: 1.0)
                        } label: {
                            Label(player.isPlaying ? "停止试听" : "试听已保存", systemImage: player.isPlaying ? "stop.fill" : "play.fill")
                        }
                        .buttonStyle(GhostButtonStyle())
                        Button {
                            startRecording()
                        } label: {
                            Label("重新录制", systemImage: "mic.fill")
                        }
                        .buttonStyle(PrimaryButtonStyle())
                    }
                    HStack(spacing: 5) {
                        Text("已保存 \(asset.duration.voiceDurationText)")
                            .font(.system(size: 11, design: .rounded))
                            .foregroundStyle(Theme.greenInk)
                        if savedFlash {
                            Text("· 保存成功")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundStyle(Theme.greenInk)
                        }
                    }
                } else {
                    Button {
                        startRecording()
                    } label: {
                        Label("录制本页", systemImage: "mic.fill")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    Text("照着上面的句子念一遍，松手后可以试听再保存。")
                        .font(.system(size: 11, design: .rounded))
                        .foregroundStyle(Theme.ink2)
                }
            }
        }
        .padding(14)
        .background(Theme.screen)
    }

    private var waveform: some View {
        HStack(spacing: 3) {
            ForEach(recorder.levels.indices, id: \.self) { i in
                Capsule()
                    .fill(recorder.isRecording ? Theme.redDeep : Theme.neutralAvatar.opacity(0.4))
                    .frame(width: 5, height: max(6, CGFloat(recorder.levels[i]) * 44))
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 48)
        .background(RoundedRectangle(cornerRadius: 14).fill(Theme.chipBg))
        .animation(.linear(duration: 0.08), value: recorder.levels)
    }

    // MARK: - 录音动作

    private func startRecording() {
        player.stop()
        recorder.requestPermission { granted in
            if granted {
                recorder.startRecording()
            } else {
                permissionAlert = true
            }
        }
    }

    private func finishRecording() {
        guard let take = recorder.stopRecording() else {
            lastTake = nil
            return
        }
        lastTake = take
    }

    private func saveTake(page: StoryPage) {
        guard let take = lastTake else { return }
        player.stop()
        let fileName = VoiceFiles.storedFileName(voiceID: narrator.id, pageID: page.id)
        let dest = VoiceFiles.directory.appendingPathComponent(fileName)

        let existing = assets.first(where: { $0.pageID == page.id && $0.voiceID == narrator.id })
        if let existing {
            VoiceFiles.deleteFile(filePath: existing.filePath)
        }
        do {
            if FileManager.default.fileExists(atPath: dest.path) {
                try FileManager.default.removeItem(at: dest)
            }
            try FileManager.default.moveItem(at: take.url, to: dest)
        } catch {
            return
        }

        if let existing {
            existing.filePath = fileName
            existing.duration = take.duration
            existing.sourceRaw = "record"
            existing.createdAt = Date()
        } else {
            context.insert(AudioAsset(pageID: page.id,
                                      voiceID: narrator.id,
                                      filePath: fileName,
                                      sourceRaw: "record",
                                      duration: take.duration))
        }
        try? context.save()
        lastTake = nil
        savedFlash = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { savedFlash = false }
    }

    // MARK: - 其他

    private var unsupportedView: some View {
        VStack(spacing: 10) {
            Image(systemName: "mic.slash")
                .font(.system(size: 30))
                .foregroundStyle(Theme.ink2)
            Text("「\(narrator.name)」使用的是个人声音，不需要逐页录音。")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
            Text("逐页录音只适用于真实录音的讲述人，比如妈妈、奶奶。")
                .font(.system(size: 12, design: .rounded))
                .foregroundStyle(Theme.ink2)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
