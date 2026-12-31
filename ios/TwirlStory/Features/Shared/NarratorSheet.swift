import SwiftUI
import SwiftData

/// 选择讲故事的声音（阶段 2）：
/// 逐页录音的讲述人 / 苹果个人声音 / 系统朗读，记住上次的选择，下次一键开始。
struct NarratorSheet: View {
    let story: Story
    var onStart: (UUID?) -> Void

    @Environment(\.modelContext) private var context
    @Query(sort: \VoiceProfile.createdAt) private var profiles: [VoiceProfile]
    @Query private var assets: [AudioAsset]
    @Query private var settingsList: [AppSettings]

    @State private var selectedID: UUID?
    @State private var hint: String?
    @State private var loaded = false

    private var settings: AppSettings? { settingsList.first }

    private var recordNarrators: [VoiceProfile] {
        profiles.filter { $0.type == .record }
    }
    private var personalNarrators: [VoiceProfile] {
        profiles.filter { $0.type == .personal }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("谁来讲故事？")
                .font(.system(size: 19, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.ink)
            Text("记住上次的讲述人，下次点一下就能直接听")
                .font(.system(size: 12, design: .rounded))
                .foregroundStyle(Theme.ink2)

            ForEach(recordNarrators) { profile in
                narratorRow(profile,
                            subtitle: recordSubtitle(profile),
                            badge: recordBadge(profile),
                            color: Color(hexString: profile.colorHex),
                            selected: selectedID == profile.id,
                            enabled: true)
            }
            ForEach(personalNarrators) { profile in
                narratorRow(profile,
                            subtitle: personalSubtitle(profile),
                            badge: profile.personalVoiceReady ? "可用" : "待设置",
                            color: Color(hexString: profile.colorHex),
                            selected: selectedID == profile.id,
                            enabled: profile.personalVoiceReady)
            }
            narratorRow(nil,
                        subtitle: "系统朗读 · 每个故事都可用",
                        badge: "始终可用",
                        color: Theme.neutralAvatar,
                        selected: selectedID == nil,
                        enabled: true)

            Button("开始播放 · 进入宝宝模式") {
                startPlayback()
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.top, 4)
            Spacer(minLength: 0)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.cream.ignoresSafeArea())
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .onAppear(perform: restoreSelection)
        .alert("先去家庭声音库", isPresented: Binding(get: { hint != nil }, set: { if !$0 { hint = nil } })) {
            Button("知道了", role: .cancel) { hint = nil }
        } message: {
            Text(hint ?? "")
        }
    }

    // MARK: - 数据

    private func restoreSelection() {
        guard !loaded else { return }
        loaded = true
        if let last = settings?.lastNarratorID,
           profiles.contains(where: { $0.id == last }) {
            selectedID = last
        }
    }

    private func recordSubtitle(_ profile: VoiceProfile) -> String {
        let count = VoiceMatch.recordedPageCount(voiceID: profile.id, assets: assets)
        return count > 0 ? "已录 \(count) 页 · 逐页录音" : "还没有录音 · 未录页面会用系统朗读"
    }

    private func recordBadge(_ profile: VoiceProfile) -> String {
        VoiceMatch.recordedPageCount(voiceID: profile.id, assets: assets) > 0 ? "推荐" : "可录制"
    }

    private func personalSubtitle(_ profile: VoiceProfile) -> String {
        if profile.personalVoiceReady, let voice = PersonalVoiceService.voice(for: profile) {
            return "个人声音 · \(voice.name) · 本机合成"
        }
        return "个人声音 · 未开启，需要授权"
    }

    // MARK: - 动作

    private func startPlayback() {
        if let id = selectedID,
           let profile = profiles.first(where: { $0.id == id }),
           profile.type == .personal, !profile.personalVoiceReady {
            hint = "「\(profile.name)」的个人声音还没开启。请到 我的 → 家庭声音库 完成授权，或先选择系统朗读。"
            return
        }
        if let settings {
            settings.lastNarratorID = selectedID
            try? context.save()
        }
        onStart(selectedID)
    }

    // MARK: - 行视图

    private func narratorRow(_ profile: VoiceProfile?, subtitle: String, badge: String, color: Color, selected: Bool, enabled: Bool) -> some View {
        Button {
            guard enabled else {
                hint = "「\(profile?.name ?? "")」的个人声音还没开启。请到 我的 → 家庭声音库 完成授权，或先选择系统朗读。"
                return
            }
            selectedID = profile?.id
        } label: {
            HStack(spacing: 10) {
                Text(String(profile?.name.prefix(1) ?? "系"))
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(color))
                VStack(alignment: .leading, spacing: 2) {
                    Text(profile?.name ?? "系统朗读")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.ink)
                    Text(subtitle)
                        .font(.system(size: 11, design: .rounded))
                        .foregroundStyle(Theme.ink2)
                        .lineLimit(1)
                }
                Spacer()
                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 17))
                        .foregroundStyle(Theme.deep)
                } else {
                    TagBadge(text: badge, background: enabled ? Theme.blueSoft : Theme.chipBg, foreground: enabled ? Theme.ink : Theme.ink2)
                }
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 16).fill(selected ? Theme.blueTint : Color.white))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(selected ? Theme.deep : Theme.line, lineWidth: selected ? 1.5 : 1))
            .opacity(enabled ? 1 : 0.6)
        }
        .buttonStyle(.plain)
    }
}
