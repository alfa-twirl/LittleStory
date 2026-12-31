import SwiftUI

/// 选择讲故事的声音。阶段 1 只有“系统朗读”可用，妈妈/爸爸的声音在阶段 2 接入。
struct NarratorSheet: View {
    let story: Story
    var onStart: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("谁来讲故事？")
                .font(.system(size: 19, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.ink)
            Text("记住上次的讲述人，下次点一下就能直接听")
                .font(.system(size: 12, design: .rounded))
                .foregroundStyle(Theme.ink2)

            narratorRow(name: "妈妈", subtitle: "已录 12 页 · 逐页录音", badge: "阶段 2", color: Theme.redDeep, selected: false, enabled: false)
            narratorRow(name: "爸爸", subtitle: "个人声音 · 本机合成", badge: "阶段 2", color: Theme.deep, selected: false, enabled: false)
            narratorRow(name: "系统朗读", subtitle: "阶段 1 可用 · 用系统语音讲故事", badge: "当前", color: Theme.neutralAvatar, selected: true, enabled: true)

            Button("开始播放 · 进入宝宝模式") { onStart() }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.top, 4)
            Spacer(minLength: 0)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.cream.ignoresSafeArea())
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func narratorRow(name: String, subtitle: String, badge: String, color: Color, selected: Bool, enabled: Bool) -> some View {
        HStack(spacing: 10) {
            Text(String(name.prefix(1)))
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(Circle().fill(color))
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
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
        .background(RoundedRectangle(cornerRadius: 16).fill(selected ? Theme.blueTint : Color.white))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(selected ? Theme.deep : Theme.line, lineWidth: selected ? 1.5 : 1))
        .opacity(enabled ? 1 : 0.6)
    }
}
