import SwiftUI
import SwiftData

struct MineView: View {
    @Environment(AppCoordinator.self) private var coordinator
    @Query(sort: \Story.createdAt, order: .reverse) private var stories: [Story]
    @Query private var settingsList: [AppSettings]
    @State private var showSettings = false
    @State private var showCharacters = false
    @State private var comingSoon: String?

    private var settings: AppSettings? { settingsList.first }
    private var myStories: [Story] { stories.filter { $0.isUserStory } }

    private var childAge: String {
        guard let birthday = settings?.childBirthday else { return "" }
        let comps = Calendar.current.dateComponents([.year, .month], from: birthday, to: Date())
        let years = comps.year ?? 0
        let months = comps.month ?? 0
        return years > 0 ? "\(years) 岁 \(months) 个月" : "\(months) 个月"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("我的")
                        .font(.system(size: 24, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.ink)
                    Spacer()
                    TagBadge(text: "家长已解锁", background: Theme.yellow, foreground: Theme.ink)
                }

                babyCard

                row(title: "家庭声音库", subtitle: "爸爸、妈妈 · 阶段 2 开放") {
                    comingSoon = "阶段 2 会加入「家庭声音库」：逐页真实录音（阶段 2）和苹果「个人声音」（阶段 2），每页按「本人录音 → 个人声音 → 系统朗读」自动匹配。"
                }
                row(title: "我的故事", subtitle: "草稿 \(myStories.filter { $0.status == .draft }.count) · 已发布 \(myStories.filter { $0.status == .published }.count)") {
                    coordinator.selectedTab = 2
                }
                row(title: "角色图鉴", subtitle: "Twirlywoos 一家 · 6 位角色") {
                    showCharacters = true
                }
                row(title: "宝宝资料", subtitle: "名字、生日 · 只存本机") {
                    showSettings = true
                }
                row(title: "设置与家长中心", subtitle: "定时播放 · 自动连播 · 存储与隐私") {
                    showSettings = true
                }

                Text("不做公开社区，不采集宝宝不必要的个人信息；家庭录音默认只保存在本机，iCloud 备份由家长主动开启。")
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
        .sheet(isPresented: $showCharacters) { CharactersView() }
        .sheet(isPresented: $showSettings) {
            if let settings {
                SettingsView(settings: settings)
            }
        }
        .alert("阶段 2 开放", isPresented: Binding(get: { comingSoon != nil }, set: { if !$0 { comingSoon = nil } })) {
            Button("知道了", role: .cancel) { comingSoon = nil }
        } message: {
            Text(comingSoon ?? "")
        }
    }

    private var babyCard: some View {
        HStack(spacing: 12) {
            FillImage(name: "chick")
                .frame(width: 46, height: 46)
                .clipShape(Circle())
                .background(Circle().fill(Color.white))
            VStack(alignment: .leading, spacing: 2) {
                Text(settings?.childName ?? "宝宝")
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.ink)
                Text("\(childAge) · 用于推荐和年龄分层")
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(Theme.ink.opacity(0.75))
            }
            Spacer()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 20).fill(Theme.yellow))
    }

    private func row(title: String, subtitle: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.ink)
                    Text(subtitle)
                        .font(.system(size: 11, design: .rounded))
                        .foregroundStyle(Theme.ink2)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.ink2)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(RoundedRectangle(cornerRadius: 16).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}
