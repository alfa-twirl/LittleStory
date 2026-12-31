import Foundation
import SwiftData

@Model
final class AppSettings {
    var childName: String
    var childBirthday: Date
    var autoPlayNext: Bool         // 关闭时即“睡眠模式：故事结束后自动停止播放”
    var timerMinutes: Int          // 0 关闭 / 5 / 10 / 15
    var speechSpeed: Double        // 0.8 / 1.0 / 1.2
    var iCloudBackup: Bool
    var lastNarratorID: UUID?      // 阶段 2：记住上次的讲述人，播放时一键开始

    init(childName: String = "宝宝",
         childBirthday: Date = Calendar.current.date(byAdding: .month, value: -20, to: Date()) ?? Date(),
         autoPlayNext: Bool = true,
         timerMinutes: Int = 0,
         speechSpeed: Double = 1.0,
         iCloudBackup: Bool = false,
         lastNarratorID: UUID? = nil) {
        self.childName = childName
        self.childBirthday = childBirthday
        self.autoPlayNext = autoPlayNext
        self.timerMinutes = timerMinutes
        self.speechSpeed = speechSpeed
        self.iCloudBackup = iCloudBackup
        self.lastNarratorID = lastNarratorID
    }
}
