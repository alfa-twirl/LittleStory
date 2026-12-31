import SwiftUI
import SwiftData
import AVFoundation

/// 苹果「个人声音」设置（阶段 2）：
/// 1. 申请授权（iOS 17+ 系统弹窗）
/// 2. 从系统里已创建的个人声音中选一个
/// 3. 试听确认
/// 声音由苹果在本机生成与合成，录音不出设备。
struct PersonalVoiceView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    var profile: VoiceProfile
    @StateObject private var speech = SpeechService()

    @State private var authState: PersonalVoiceAuthState?
    @State private var voices: [AVSpeechSynthesisVoice] = []

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    introCard
                    if authState == .authorized {
                        authorizedContent
                    } else if authState == .denied {
                        deniedContent
                    } else {
                        unsupportedContent
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 6)
                .padding(.bottom, 24)
            }
            .background(Theme.cream.ignoresSafeArea())
            .navigationTitle("个人声音 · \(profile.name)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") {
                        speech.stop()
                        try? context.save()
                        dismiss()
                    }
                }
            }
            .onAppear(perform: refresh)
        }
    }

    private func refresh() {
        authState = PersonalVoiceService.currentStatus
        voices = PersonalVoiceService.personalVoices()
    }

    // MARK: - 状态区块

    private var introCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("用自己的嗓音，读所有的故事")
                .font(.system(size: 15, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.ink)
            Text("家长先在系统 设置 → 辅助功能 → 个人声音 里，按提示朗读约 15 分钟句子创建声音（支持普通话）。创建后在这里授权并选用，App 就能用这个声音朗读任何故事，不需要逐页录音。")
                .font(.system(size: 11, design: .rounded))
                .foregroundStyle(Theme.ink2)
            Text("录音与合成都发生在设备上，声音不会上传到任何服务器。")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.greenInk)
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 10).fill(Theme.greenSoft))
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 18).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.line, lineWidth: 1))
    }

    @ViewBuilder
    @ViewBuilder
    private var authorizedContent: some View {
        if voices.isEmpty {
            emptyVoicesCard
        } else {
            VStack(alignment: .leading, spacing: 8) {
                Text("选择「\(profile.name)」使用的声音")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink)
                ForEach(voices, id: \.identifier) { voice in
                    voiceRow(voice)
                }
            }
            Button {
                tryTest()
            } label: {
                Label(speech.isSpeaking ? "停止试听" : "试听当前声音", systemImage: speech.isSpeaking ? "stop.fill" : "play.circle.fill")
            }
            .buttonStyle(PrimaryButtonStyle())
        }
    }

    private func voiceRow(_ voice: AVSpeechSynthesisVoice) -> some View {
        let isOn = profile.voiceIdentifier == voice.identifier
            || (profile.voiceIdentifier.isEmpty && voice.identifier == voices.first?.identifier)
        return Button {
            profile.voiceIdentifier = voice.identifier
            try? context.save()
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "person.wave.2.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(isOn ? Theme.deep : Theme.ink2)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(isOn ? Theme.blueSoft : Theme.chipBg))
                VStack(alignment: .leading, spacing: 2) {
                    Text(voice.name)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.ink)
                    Text(voice.quality == .premium ? "优质音质" : (voice.quality == .enhanced ? "增强音质" : "标准音质"))
                        .font(.system(size: 11, design: .rounded))
                        .foregroundStyle(Theme.ink2)
                }
                Spacer()
                if isOn {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 18))
                        .foregroundStyle(Theme.deep)
                }
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 16).fill(isOn ? Theme.blueTint : Color.white))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(isOn ? Theme.deep : Theme.line, lineWidth: isOn ? 1.5 : 1))
        }
        .buttonStyle(.plain)
    }

    private var emptyVoicesCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("还没有可用的个人声音")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.ink)
            Text("授权已通过，但系统里还没有创建过个人声音。请到 设置 → 辅助功能 → 个人声音 创建，完成后回到这里刷新。")
                .font(.system(size: 12, design: .rounded))
                .foregroundStyle(Theme.ink2)
            Button("重新检查") { refresh() }
                .buttonStyle(GhostButtonStyle())
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line, lineWidth: 1))
    }

    private var deniedContent: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("授权被拒绝")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.ink)
            Text("到 系统设置 → Twirl Story → 个人声音 重新允许，或回到这里再次申请。")
                .font(.system(size: 12, design: .rounded))
                .foregroundStyle(Theme.ink2)
            Button("再次申请授权") {
                PersonalVoiceService.requestAuthorization { state in
                    authState = state
                    voices = PersonalVoiceService.personalVoices()
                }
            }
            .buttonStyle(PrimaryButtonStyle())
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line, lineWidth: 1))
    }

    private var unsupportedContent: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("此设备暂不支持个人声音")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.ink)
            Text("需要 iOS 17 以上、支持个人声音的机型，并且在系统里创建过。可以先使用逐页录音或系统朗读。")
                .font(.system(size: 12, design: .rounded))
                .foregroundStyle(Theme.ink2)
            Button("申请授权") {
                PersonalVoiceService.requestAuthorization { state in
                    authState = state
                    voices = PersonalVoiceService.personalVoices()
                }
            }
            .buttonStyle(GhostButtonStyle())
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line, lineWidth: 1))
    }

    // MARK: - 试听

    private func tryTest() {
        if speech.isSpeaking {
            speech.stop()
            return
        }
        guard let voice = PersonalVoiceService.voice(for: profile) else { return }
        speech.speak("你好呀，我是\(profile.name)，我来给宝宝讲故事。", speed: 1.0, voice: voice, personalVoice: true)
    }
}
