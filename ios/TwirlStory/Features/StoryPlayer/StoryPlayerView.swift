import SwiftUI
import SwiftData
import Combine

/// 宝宝模式全屏播放器：背景 + 角色 + 文字 + 控制 四层结构
struct StoryPlayerView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Story.sortIndex) private var allStories: [Story]
    @Query private var settingsList: [AppSettings]
    @Query(sort: \StoryCharacter.sortIndex) private var characters: [StoryCharacter]
    @Query(sort: \VoiceProfile.createdAt) private var voiceProfiles: [VoiceProfile]
    @Query private var assets: [AudioAsset]

    @State private var story: Story
    @State private var index = 0
    @State private var playing = false
    @State private var pausedMid = false
    @State private var autoNext = true
    @State private var speed = 1.0
    @State private var finished = false
    @State private var finishedByTimer = false
    @State private var showGate = false
    @State private var elapsed = 0
    @State private var setupDone = false
    @State private var holdWork: DispatchWorkItem?
    @State private var narratorID: UUID?
    @State private var currentSource: PageVoiceSource = .system
    @StateObject private var speech = SpeechService()
    @StateObject private var audio = AudioPlayerService()

    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    init(story: Story, narratorID: UUID? = nil) {
        _story = State(initialValue: story)
        _narratorID = State(initialValue: narratorID)
    }

    // MARK: - 派生数据

    private var pages: [StoryPage] { story.sortedPages }

    private var currentPage: StoryPage? {
        index < pages.count ? pages[index] : nil
    }

    private var narrator: VoiceProfile? {
        voiceProfiles.first(where: { $0.id == narratorID })
    }

    /// 当前页实际会被使用到的声音来源（用于角标显示）
    private var liveSource: PageVoiceSource? {
        guard let page = currentPage else { return nil }
        return VoiceMatch.resolve(page: page, narrator: narrator, assets: assets)
    }

    /// 引擎当前进度：录音用播放器进度，合成用朗读进度
    private var playbackProgress: Double {
        if case .recorded = currentSource { return audio.progress }
        return speech.progress
    }

    private var pageText: String { currentPage?.text ?? "" }

    private var pageImage: String { currentPage?.imageAsset ?? story.coverAsset }

    private var pageCharacter: StoryCharacter? {
        var ids: [String] = []
        if let page = currentPage, !page.characterIDs.isEmpty {
            ids = page.characterIDs
        } else {
            ids = story.characterIDs
        }
        guard let id = ids.first else { return nil }
        return characters.first(where: { $0.id == id })
    }

    private var autoPlayNext: Bool { settingsList.first?.autoPlayNext ?? true }

    private var timerLimitSeconds: Int { (settingsList.first?.timerMinutes ?? 0) * 60 }

    // MARK: - 界面

    var body: some View {
        VStack(spacing: 0) {
            scene
            controls
        }
        .background(Theme.screen.ignoresSafeArea())
        .statusBarHidden(true)
        .onAppear(perform: onAppearSetup)
        .onDisappear {
            holdWork?.cancel()
            stopEngines()
        }
        .onReceive(ticker) { _ in tickTimer() }
        .sheet(isPresented: $showGate) {
            ParentGateView {
                showGate = false
                exitPlayer()
            }
        }
    }

    private var scene: some View {
        ZStack(alignment: .bottom) {
            FillImage(name: pageImage)
                .ignoresSafeArea(edges: .top)
            LinearGradient(colors: [.clear, Color.black.opacity(0.72)], startPoint: .center, endPoint: .bottom)

            if let c = pageCharacter {
                Image(c.assetName)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 96, height: 96)
                    .clipShape(Circle())
                    .background(Circle().fill(Color.white))
                    .overlay(Circle().stroke(Color.white, lineWidth: 5))
                    .shadow(color: .black.opacity(0.22), radius: 10, y: 6)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .padding(.trailing, 14)
                    .padding(.bottom, 168)
                    .allowsHitTesting(false)
            }

            VStack(spacing: 8) {
                Text(story.title)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.85))
                Text(pageText)
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.7)
                    .padding(.horizontal, 18)
                HStack(spacing: 5) {
                    ForEach(pages.indices, id: \.self) { i in
                        Capsule()
                            .fill(i == index ? Color.white : Color.white.opacity(0.45))
                            .frame(width: i == index ? 16 : 6, height: 6)
                    }
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.3))
                        Capsule().fill(Theme.yellow).frame(width: geo.size.width * playbackProgress)
                    }
                }
                .frame(height: 4)
                .padding(.horizontal, 26)
            }
            .padding(.bottom, 14)
            .allowsHitTesting(false)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture { advance() }
        .overlay(alignment: .topLeading) { exitPill }
        .overlay(alignment: .topTrailing) { narratorPill }
        .overlay {
            if finished { endOverlay }
        }
    }

    private var exitPill: some View {
        Text("长按 1 秒退出")
            .font(.system(size: 12, weight: .bold, design: .rounded))
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Capsule().fill(Color.white.opacity(0.86)))
            .padding(.leading, 14)
            .padding(.top, 14)
            .onLongPressGesture(minimumDuration: 1.0) {
                if playing {
                    pauseEngine()
                    pausedMid = true
                    playing = false
                }
                showGate = true
            }
    }

    private var narratorPill: some View {
        HStack(spacing: 4) {
            Text(narrator?.name ?? "系统")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.ink)
            Text(sourceLabel)
                .font(.system(size: 10, design: .rounded))
                .foregroundStyle(Theme.ink2)
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 6)
        .background(Capsule().fill(Color.white.opacity(0.88)))
        .padding(.trailing, 14)
        .padding(.top, 14)
        .allowsHitTesting(false)
    }

    private var sourceLabel: String {
        switch liveSource ?? currentSource {
        case .recorded: return "录音"
        case .personalVoice: return "个人声音"
        case .system: return "朗读"
        }
    }

    private var endOverlay: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
            VStack(spacing: 8) {
                Text(finishedByTimer ? "到时间啦" : "故事讲完啦")
                    .font(.system(size: 20, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.ink)
                Text(finishedByTimer ? "晚安，做个好梦。" : "晚安，好梦。")
                    .font(.system(size: 13, design: .rounded))
                    .foregroundStyle(Theme.ink2)
                HStack(spacing: 10) {
                    Button("再听一遍") { replayFromStart() }
                        .buttonStyle(PrimaryButtonStyle())
                    Button("返回首页") { exitPlayer() }
                        .buttonStyle(GhostButtonStyle())
                }
                .padding(.top, 6)
            }
            .padding(22)
            .frame(width: 270)
            .background(RoundedRectangle(cornerRadius: 24).fill(Color.white))
        }
    }

    private var controls: some View {
        VStack(spacing: 10) {
            HStack(spacing: 24) {
                circleButton(symbol: "backward.fill", size: 52, background: Theme.chipBg, foreground: Theme.ink) {
                    previousPage()
                }
                circleButton(symbol: playing ? "pause.fill" : "play.fill", size: 66, background: Theme.ink, foreground: .white) {
                    togglePlay()
                }
                circleButton(symbol: "forward.fill", size: 52, background: Theme.chipBg, foreground: Theme.ink) {
                    advance()
                }
            }
            HStack(spacing: 8) {
                softButton(title: "自动翻页 · \(autoNext ? "开" : "关")", on: autoNext) {
                    autoNext.toggle()
                }
                softButton(title: "语速 \(String(format: "%.1f", speed))x", on: false) {
                    cycleSpeed()
                }
                softButton(title: "重播本页", on: false) {
                    replayPage()
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 12)
        .padding(.bottom, 14)
        .background(Theme.screen)
    }

    private func circleButton(symbol: String, size: CGFloat, background: Color, foreground: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size * 0.36, weight: .bold))
                .foregroundStyle(foreground)
                .frame(width: size, height: size)
                .background(Circle().fill(background))
        }
        .buttonStyle(.plain)
    }

    private func softButton(title: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(on ? Theme.deep : Theme.ink2)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(on ? Theme.blueTint : Theme.chipBg))
        }
        .buttonStyle(.plain)
    }

    // MARK: - 播放逻辑

    private func onAppearSetup() {
        guard !setupDone else { return }
        setupDone = true
        let allProgress = (try? context.fetch(FetchDescriptor<PlaybackProgress>())) ?? []
        let saved = allProgress.first(where: { $0.storyID == story.id })?.pageIndex ?? 0
        index = min(max(0, saved), max(0, pages.count - 1))
        if let s = settingsList.first {
            speed = s.speechSpeed
            autoNext = s.autoPlayNext
        }
        speech.onFinish = { self.pageSpoken() }
        audio.onFinish = { self.pageSpoken() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            if !self.playing && !self.finished { self.startSpeaking() }
        }
    }

    /// 按设计稿顺序为本页挑选声音：本人录音 → 个人声音 → 系统朗读
    private func startSpeaking() {
        guard index < pages.count, let page = currentPage else { return }
        holdWork?.cancel()
        pausedMid = false
        playing = true
        let source = VoiceMatch.resolve(page: page, narrator: narrator, assets: assets)
        currentSource = source
        switch source {
        case .recorded(let asset):
            audio.play(filePath: asset.filePath, rate: speed)
        case .personalVoice(let voice):
            speech.speak(pageText, speed: speed, voice: voice, personalVoice: voice != nil)
        case .system:
            speech.speak(pageText, speed: speed)
        }
    }

    // MARK: - 播放引擎路由（录音走播放器，合成走朗读器）

    private func pauseEngine() {
        if case .recorded = currentSource { audio.pause() } else { speech.pause() }
    }

    private func resumeEngine() {
        if case .recorded = currentSource { audio.resume() } else { speech.resume() }
    }

    private func stopEngines() {
        audio.stop()
        speech.stop()
    }

    private func togglePlay() {
        if finished {
            replayFromStart()
            return
        }
        if pausedMid {
            resumeEngine()
            pausedMid = false
            playing = true
        } else if playing {
            pauseEngine()
            pausedMid = true
            playing = false
        } else {
            startSpeaking()
        }
    }

    /// 当前页自然读完
    private func pageSpoken() {
        holdWork?.cancel()
        guard !finished else { return }
        guard autoNext else {
            playing = false
            return
        }
        // 讲完本页后停 1.5 秒再翻页
        let work = DispatchWorkItem { self.advance() }
        holdWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5, execute: work)
    }

    private func advance() {
        holdWork?.cancel()
        guard !finished, !pages.isEmpty else { return }
        if index < pages.count - 1 {
            index += 1
            saveProgress()
            if playing {
                startSpeaking()
            } else {
                stopEngines()
                pausedMid = false
            }
        } else {
            finishStory(timerStop: false)
        }
    }

    private func previousPage() {
        holdWork?.cancel()
        guard index > 0 else { return }
        index -= 1
        finished = false
        saveProgress()
        if playing {
            startSpeaking()
        } else {
            stopEngines()
            pausedMid = false
        }
    }

    private func replayPage() {
        holdWork?.cancel()
        if pausedMid {
            stopEngines()
            pausedMid = false
        }
        startSpeaking()
    }

    private func replayFromStart() {
        holdWork?.cancel()
        finished = false
        finishedByTimer = false
        index = 0
        saveProgress()
        startSpeaking()
    }

    private func cycleSpeed() {
        let options = [0.8, 1.0, 1.2]
        let current = options.firstIndex(where: { abs($0 - speed) < 0.01 }) ?? 1
        speed = options[(current + 1) % options.count]
        if playing {
            startSpeaking()
        }
    }

    private func finishStory(timerStop: Bool) {
        holdWork?.cancel()
        stopEngines()
        playing = false
        pausedMid = false
        finished = true
        finishedByTimer = timerStop
        saveProgress()
        guard !timerStop, autoPlayNext, let next = nextStory() else { return }
        let work = DispatchWorkItem { self.loadStory(next) }
        holdWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5, execute: work)
    }

    private func loadStory(_ next: Story) {
        holdWork?.cancel()
        stopEngines()
        story = next
        index = 0
        finished = false
        finishedByTimer = false
        saveProgress()
        startSpeaking()
    }

    private func nextStory() -> Story? {
        let list = allStories.filter { $0.status == .published && !$0.sortedPages.isEmpty }
        guard list.count > 1, let i = list.firstIndex(where: { $0.id == story.id }) else { return nil }
        return list[(i + 1) % list.count]
    }

    private func tickTimer() {
        if playing { elapsed += 1 }
        if timerLimitSeconds > 0 && elapsed >= timerLimitSeconds && !finished {
            finishStory(timerStop: true)
        }
    }

    private func exitPlayer() {
        holdWork?.cancel()
        stopEngines()
        saveProgress()
        dismiss()
    }

    private func saveProgress() {
        let storyID = story.id
        let all = (try? context.fetch(FetchDescriptor<PlaybackProgress>())) ?? []
        if let existing = all.first(where: { $0.storyID == storyID }) {
            existing.pageIndex = index
            existing.updatedAt = Date()
        } else {
            context.insert(PlaybackProgress(storyID: storyID, pageIndex: index))
        }
        try? context.save()
    }
}
