import SwiftUI
import SwiftData

@main
struct TwirlStoryApp: App {
    private let container: ModelContainer

    init() {
        let schema = Schema([
            Story.self,
            StoryPage.self,
            StoryCharacter.self,
            VoiceProfile.self,
            AudioAsset.self,
            PlaybackProgress.self,
            AppSettings.self
        ])
        container = Self.makeContainer(schema: schema)
    }

    /// 依次尝试：正常打开 → 旧库无法迁移时清理重建 → 内存库兜底。
    /// 任何情况下都不在启动时崩溃（闪退比丢旧库更糟）。
    private static func makeContainer(schema: Schema) -> ModelContainer {
        let onDisk = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [onDisk])
        } catch {
            // 清理旧库（含 -wal / -shm 边车文件）后重建；内置故事会由 SeedData 重新写入
            let storePath = URL.applicationSupportDirectory.appending(path: "default.store").path
            for suffix in ["", "-wal", "-shm"] {
                try? FileManager.default.removeItem(atPath: storePath + suffix)
            }
            if let rebuilt = try? ModelContainer(for: schema, configurations: [onDisk]) {
                return rebuilt
            }
            let inMemory = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            if let memory = try? ModelContainer(for: schema, configurations: [inMemory]) {
                return memory
            }
            fatalError("无法创建本地数据库")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.light)
        }
        .modelContainer(container)
    }
}
