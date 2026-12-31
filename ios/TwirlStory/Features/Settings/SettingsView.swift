import SwiftUI
import SwiftData

struct SettingsView: View {
    @Bindable var settings: AppSettings
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    private let timerOptions = [0, 5, 10, 15]
    private let speedOptions = [0.8, 1.0, 1.2]

    private var ageText: String {
        let comps = Calendar.current.dateComponents([.year, .month], from: settings.childBirthday, to: Date())
        let years = comps.year ?? 0
        let months = comps.month ?? 0
        return years > 0 ? "\(years) 岁 \(months) 个月" : "\(months) 个月"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("宝宝资料（只存本机）") {
                    TextField("名字", text: $settings.childName)
                    DatePicker("生日", selection: $settings.childBirthday, in: ...Date(), displayedComponents: .date)
                    LabeledContent("年龄", value: ageText)
                }

                Section("播放") {
                    Toggle("睡眠模式：故事结束后自动停止播放", isOn: Binding(
                        get: { !settings.autoPlayNext },
                        set: { settings.autoPlayNext = !$0 }
                    ))
                    Picker("定时播放", selection: $settings.timerMinutes) {
                        ForEach(timerOptions, id: \.self) { minutes in
                            Text(timerLabel(minutes)).tag(minutes)
                        }
                    }
                    Picker("朗读速度", selection: $settings.speechSpeed) {
                        ForEach(speedOptions, id: \.self) { value in
                            Text(String(format: "%.1fx", value)).tag(value)
                        }
                    }
                }

                Section("存储与隐私") {
                    LabeledContent("故事与录音", value: "本机存储")
                    Toggle("iCloud 备份（家长主动开启）", isOn: $settings.iCloudBackup)
                    LabeledContent("家长验证", value: "已关闭")
                    Button("删除我的故事与草稿", role: .destructive) {
                        deleteUserStories()
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.cream)
            .navigationTitle("设置与家长中心")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") {
                        try? context.save()
                        dismiss()
                    }
                }
            }
        }
    }

    private func timerLabel(_ minutes: Int) -> String {
        minutes == 0 ? "关闭" : "\(minutes) 分钟"
    }

    private func deleteUserStories() {
        let all = (try? context.fetch(FetchDescriptor<Story>())) ?? []
        for story in all where story.isUserStory {
            context.delete(story)
        }
        try? context.save()
    }
}
