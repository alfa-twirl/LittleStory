import SwiftUI
import SwiftData

struct RootView: View {
    @Environment(\.modelContext) private var context
    @State private var coordinator = AppCoordinator()
    @State private var unlocked = false
    @State private var showGate = false
    @State private var gateTarget = 0
    @State private var seeded = false

    var body: some View {
        @Bindable var coordinator = coordinator
        TabView(selection: $coordinator.selectedTab) {
            HomeView()
                .tabItem { Label("首页", systemImage: "house.fill") }
                .tag(0)
            StoryLibraryView()
                .tabItem { Label("故事库", systemImage: "book.fill") }
                .tag(1)
            CreateView()
                .tabItem { Label("创作", systemImage: "plus.circle.fill") }
                .tag(2)
            MineView()
                .tabItem { Label("我的", systemImage: "person.fill") }
                .tag(3)
        }
        .tint(Theme.deep)
        .fontDesign(.rounded)
        .environment(coordinator)
        .onChange(of: coordinator.selectedTab) { oldValue, newValue in
            if (newValue == 2 || newValue == 3) && !unlocked {
                gateTarget = newValue
                coordinator.selectedTab = oldValue
                showGate = true
            }
        }
        .sheet(isPresented: $showGate) {
            ParentGateView {
                unlocked = true
                coordinator.selectedTab = gateTarget
                showGate = false
            }
        }
        .sheet(item: $coordinator.narratorStory) { story in
            NarratorSheet(story: story) { narratorID in
                coordinator.startPlayer(story, narratorID: narratorID)
            }
        }
        .fullScreenCover(item: $coordinator.playerRoute) { route in
            StoryPlayerView(story: route.story, narratorID: route.narratorID)
        }
        .onAppear {
            if !seeded {
                seeded = true
                SeedData.seedIfNeeded(context: context)
            }
        }
    }
}
