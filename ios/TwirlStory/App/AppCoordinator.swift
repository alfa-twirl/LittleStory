import SwiftUI
import Observation

/// 跨页面协调：Tab 切换、讲述人弹层、宝宝模式播放器
@Observable
final class AppCoordinator {
    var selectedTab = 0
    var narratorStory: Story?
    var playerStory: Story?

    func openNarrator(for story: Story) {
        narratorStory = story
    }

    /// 先收起讲述人弹层，再进入全屏宝宝模式
    func startPlayer(_ story: Story) {
        narratorStory = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
            self?.playerStory = story
        }
    }
}
