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
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            container = try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("无法创建本地数据库：\(error)")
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
