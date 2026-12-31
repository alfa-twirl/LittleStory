# Twirl Story · iOS（阶段 1 · 基础 App）

按 `docs/LittleStory-App-设计方案-v3.html` 第 12 章「开发路线 · 阶段 1」实现的原生 iOS 工程（SwiftUI + SwiftData + AVFoundation）。

## 阶段 1 范围

- 首页及底部导航（首页 / 故事库 / 创作 / 我的）
- 故事库：搜索、年龄筛选、类型筛选、继续听、我的故事
- 故事播放（宝宝模式）：背景 + 角色 + 文字 + 控制 四层结构；点屏翻页；讲完停 1.5 秒自动翻页；上一页 / 暂停 / 下一页；重播本页；语速 0.8 / 1.0 / 1.2；系统朗读（AVSpeechSynthesizer）；记住播放进度；整本读完可自动连播下一本；定时播放（5 / 10 / 15 分钟）；长按左上角 1 秒 + 家长验证退出
- 故事编辑（自己写）：6 步编辑器 —— 故事资料 → 页面文字 → 选择角色 → 选择插画 → 添加声音（阶段 1 仅系统朗读）→ 预览试听 → 保存草稿 / 保存并发布；支持编辑与删除自己的故事
- 我的：宝宝资料、我的故事入口、角色图鉴、设置与家长中心
- 设置：宝宝资料、睡眠模式（停止连播）、定时播放、朗读速度、iCloud 备份开关（仅记录）、删除我的故事
- 本地数据存储：SwiftData（Story / StoryPage / StoryCharacter / VoiceProfile / AudioAsset / PlaybackProgress / AppSettings）
- 宝宝模式与家长验证：进入「创作」「我的」及退出宝宝模式前需通过算术题验证
- 内置 6 个预设故事与 6 位 Twirlywoos 角色（素材与配色见设计稿第 3 章）

阶段 2 及以后（逐页录音、苹果「个人声音」、AI 模板写作、导入 TXT/PDF/Word、AI 插画）只留了入口提示与数据模型，未实现。

## 打开与运行（需要 Mac + Xcode 16 或更新）

1. 用 Xcode 打开 `ios/TwirlStory.xcodeproj`。
2. 选中 `TwirlStory` target → Signing & Capabilities → 选择你的 Team，必要时改 `PRODUCT_BUNDLE_IDENTIFIER`（当前为 `com.family.twirlstory`）。
3. 选择 iPhone 模拟器或真机（iOS 17.0+）运行。

## 目录

```
ios/
├─ TwirlStory.xcodeproj          Xcode 工程（使用文件夹同步组，新增 Swift 文件自动进工程）
├─ Config/Info.plist             后台音频、麦克风用途说明、启动屏
└─ TwirlStory/
   ├─ App/                       TwirlStoryApp、RootView（Tab + 家长验证）、AppCoordinator、Theme
   ├─ Models/                    Story、StoryPage、StoryCharacter、VoiceProfile、AudioAsset、PlaybackProgress、AppSettings
   ├─ Persistence/               SeedData（内置故事 / 角色 / 默认设置）
   ├─ Services/                  SpeechService（AVSpeechSynthesizer 系统朗读）
   ├─ Features/                  Home、StoryLibrary、StoryPlayer、StoryCreator、StoryEditor、Mine、Settings、ParentGate、Characters、Shared
   └─ Resources/                 Assets.xcassets（App 图标、强调色，以及 17 个图片 imageset：角色 / 插画 / 主视觉）
```

## 云端打包（Codemagic · 未签名 IPA）

仓库根目录的 `codemagic.yaml` 提供手动触发的工作流 `ios-livecontainer-ipa`（`working_directory: ios`，Xcode 16.0）：用 `xcodebuild` 做 Release 免签名构建，把 `TwirlStory.app` 按 `Payload/` 结构压成 `TwirlStory-livecontainer-unsigned.ipa`，供 LiveContainer（JIT-Less 自动重签）、SideStore / AltStore 或 Sideloadly 安装。不需要 Apple Developer 证书和描述文件。

1. 打开 https://codemagic.io/start/ → 用 GitHub 登录 → 选择仓库 `alfa-twirl/LittleStory`
2. 选择 `codemagic.yaml` 配置 → 选中工作流 `ios-livecontainer-ipa` → Start new build（只手动触发，push 不自动消耗免费分钟）
3. 构建完成后在 Artifacts 下载 `TwirlStory-livecontainer-unsigned.ipa`

注意：Codemagic 拉的是 GitHub 上的代码，改完工程要先 push 到 `main` 再构建；如提示 `xcode: "16.0"` 不可用，改成当时支持的 16.x 或 `latest` 即可。构建脚本里的校验步骤会打印 `Info.plist` 关键字段（含 `UIBackgroundModes=audio`）并确认 IPA 未签名。

## 说明

- 工程按 Xcode 16+ 的 `PBXFileSystemSynchronizedRootGroup`（objectVersion 77）编写，`TwirlStory/` 目录下的文件会自动加入编译，无需手动拖入工程。
- 本工程在 Windows 上编写，未能在 Xcode 中编译验证；首次在 Mac 上打开如遇到签名或工程格式问题，可用 Xcode 新建一个 App 工程（SwiftUI、SwiftData、iOS 17）后把 `TwirlStory/` 与 `Config/Info.plist` 拷入即可。
