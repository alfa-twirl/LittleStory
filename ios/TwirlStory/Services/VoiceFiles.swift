import Foundation

/// 家庭录音文件统一放在 Application Support/Recordings 下。
/// AudioAsset.filePath 只存文件名，路径在这里解析，避免移动容器后路径失效。
enum VoiceFiles {
    static var directory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let dir = base.appendingPathComponent("Recordings", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    /// 由 AudioAsset.filePath 解析出完整 URL
    static func url(forFilePath filePath: String) -> URL {
        if filePath.hasPrefix("/") { return URL(fileURLWithPath: filePath) }
        return directory.appendingPathComponent(filePath)
    }

    /// 稳定的存储文件名：一个讲述人的一页一个文件，重录时直接覆盖
    static func storedFileName(voiceID: UUID, pageID: UUID) -> String {
        "voice-\(voiceID.uuidString.prefix(8))-page-\(pageID.uuidString.prefix(8)).m4a"
    }

    static func deleteFile(filePath: String) {
        let url = url(forFilePath: filePath)
        try? FileManager.default.removeItem(at: url)
    }

    /// 删除某个讲述人的全部音频文件
    static func deleteAllFiles(voiceID: UUID, assets: [AudioAsset]) {
        for asset in assets where asset.voiceID == voiceID {
            deleteFile(filePath: asset.filePath)
        }
    }
}
