# Twirl Story · iOS（阶段 1 + 阶段 2 · 家庭声音）

按 `docs/LittleStory-App-设计方案-v3.html` 第 12 章「开发路线」实现的原生 iOS 工程（SwiftUI + SwiftData + AVFoundation）。

## 阶段 1 范围

- 首页及底部导航（首页 / 故事库 / 创作 / 我的）
- 故事库：搜索、年龄筛选、类型筛选、继续听、我的故事
- 故事播放（宝宝模式）：背景 + 角色 + 文字 + 控制 四层结构；点屏翻页；讲完停 1.5 秒自动翻页；上一页 / 暂停 / 下一页；重播本页；语速 0.8 / 1.0 / 1.2；系统朗读（AVSpeechSynthesizer）；记住播放进度；整本读完可自动连播下一本；定时播放（5 / 10 / 15 分钟）；左上角「退出」按钮单击直接退出
- 故事编辑（自己写）：6 步编辑器 —— 故事资料 → 页面文字 → 选择角色 → 选择插画 → 添加声音 → 预览试听 → 保存草稿 / 保存并发布；支持编辑与删除自己的故事
- 我的：宝宝资料、我的故事入口、角色图鉴、设置与家长中心
- 设置：宝宝资料、睡眠模式（停止连播）、定时播放、朗读速度、iCloud 备份开关（仅记录）、删除我的故事
- 本地数据存储：SwiftData（Story / StoryPage / StoryCharacter / VoiceProfile / AudioAsset / PlaybackProgress / AppSettings）
- 宝宝模式与家长验证：家长验证当前暂时关闭（进入「创作」「我的」、退出播放器均直接可用）；`ParentGateView` 保留，后续可随时恢复
- 内置 6 个预设故事与 6 位 Twirlywoos 角色（素材与配色见设计稿第 3 章）

## 阶段 2 范围（本次新增 · 家庭声音）

- **家庭声音库**（我的 → 家庭声音库）：固定「妈妈」「爸爸」两位讲述人，未设置时均显示「待设置」；可重命名、删除（删除时连带清理录音文件与记录）。「添加其他讲述人」功能暂时隐藏，后续可恢复
- **录音室逐页录音**（AVAudioRecorder）：选故事 → 选页 → 照句录制，实时波形与计时，录音过短自动丢弃；试听 / 重录 / 保存；保存为 AAC 存到本机 `Application Support/Recordings`，按 `AudioAsset(pageID × voiceID)` 绑定到具体页面
- **苹果「个人声音」**（iOS 17+）：授权申请（`AVSpeechSynthesizer.requestPersonalVoiceAuthorization`）、系统个人声音列表选用、试听；未开启个人声音的页面自动回退系统朗读
- **讲述人选择**：播放前的弹层换成真实讲述人（逐页录音 / 个人声音 / 系统朗读），记住上次的选择（`AppSettings.lastNarratorID`），下次一键开始
- **播放时声音匹配**：每一页按「本人录音 → 个人声音 → 系统朗读」自动匹配（`VoiceMatch.resolve`）；录音用 `AVAudioPlayer` 播放，支持 0.8 / 1.0 / 1.2 变速与进度条；播放器右上角角标显示当前讲述人与来源（录音 / 个人声音 / 朗读）
- **编辑器「添加声音」步骤真实化**：逐页录音讲述人可一键进入录音室（新故事先自动保存草稿）；个人声音讲述人可跳转设置；预览试听按匹配顺序播放
- **数据一致性**：编辑故事时按页码原地更新，保留 `pageID`，已有录音不失效；删除页面 / 删除故事时同步清理录音文件；语音速度与自动翻页对录音同样生效
- 麦克风用途说明已在 Info.plist（`NSMicrophoneUsageDescription`）；录音只保存在本机

阶段 3 及以后（角色动画、AI 模板写作、导入 TXT/PDF/Word、AI 插画、第三方声音克隆）保留入口提示，未实现。

### 家庭声音使用路径

1. 我的 → 家庭声音库 → 选讲述人（如「妈妈」）→ 打开录音室 → 选故事 → 逐页录制（试听后保存）
2. 「爸爸」默认是个人声音类型：先在系统 设置 → 辅助功能 → 个人声音 创建声音，再到家庭声音库授权并选用
3. 回到首页 / 故事库点任意故事 → 选讲述人 → 开始播放；未录制的页面自动用个人声音或系统朗读补齐

### 已知限制

- 在编辑器里删除中间某页后，后面页面的录音会随页码整体前移，可能与新文字不对应；录音室会提示重录。修正方案（把录音绑定到内容而非页码）留到阶段 4。
- 苹果「个人声音」需要 iOS 17+、支持的机型，且家长先在系统里创建；模拟器上不可用（显示「暂不支持」），属正常现象。
- 个人声音的中文音色偏平稳；若不满足，阶段 4 可接入第三方声音克隆（需明确授权与上传提示）。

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
   ├─ App/                       TwirlStoryApp、RootView（Tab）、AppCoordinator（含播放路由）、Theme
   ├─ Models/                    Story、StoryPage、StoryCharacter、VoiceProfile（讲述人）、AudioAsset、PlaybackProgress、AppSettings
   ├─ Persistence/               SeedData（内置故事 / 角色 / 默认讲述人 / 默认设置）
   ├─ Services/                  SpeechService（系统/个人声音朗读）、AudioRecorderService（录音室）、
   │                             AudioPlayerService（录音播放）、PersonalVoiceService（iOS 17 个人声音）、
   │                             VoiceMatch（录音→个人声音→系统朗读 匹配）、VoiceFiles（录音文件管理）
   ├─ Features/                  Home、StoryLibrary、StoryPlayer、StoryCreator、StoryEditor、Mine、Settings、
   │                             ParentGate、Characters、Shared（NarratorSheet）、VoiceLibrary（家庭声音库 /
   │                             录音室 / 个人声音设置）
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
