# LotusPlayer / 莲影播放器 — iOS 工程

SwiftUI + AVFoundation 原生播放器，目标 iOS 16+，Swift 5.9，支持 iPhone / iPad。

## 环境边界与打开方式

本机没有 macOS / Xcode，无法在此完成真实编译与签名；但目录中**已附带可直接打开的 `LotusPlayer.xcodeproj`**（含 `App` 与 `LotusPlayerTests` 两个 target、shared scheme、全部源码与资源引用）。把目录拷到 Mac 后：

```bash
open LotusPlayer.xcodeproj
```

在 Xcode → Target `LotusPlayer` → Signing & Capabilities 中选择 Team（会自动写入 `DEVELOPMENT_TEAM`，不要提交到仓库），并把 Bundle ID `com.example.lotusplayer` 替换为全球唯一的 ID；也可 `python3 ../install/configure.py <ID>` 一次同步 Xcode 工程、`project.yml` 与上架元数据。完整签名说明见 [`../install/MAC-BUILD.md`](../install/MAC-BUILD.md)。

`project.yml` 是等价的 XcodeGen 备份描述：若改动了工程结构，用 `python3 ../install/generate_xcodeproj.py` 重建 `.xcodeproj`；不要与 `xcodegen generate` 混用（后者会覆盖前者）。

```bash
xcodebuild -project LotusPlayer.xcodeproj -scheme LotusPlayer -destination 'platform=iOS Simulator,name=iPhone 15' test
xcodebuild -project LotusPlayer.xcodeproj -scheme LotusPlayer -configuration Release -archivePath ./build/LotusPlayer.xcarchive archive
```

## 目录

| 路径 | 用途 |
|------|------|
| `App.swift` | `@main` 入口 + AppDelegate（AVAudioSession / 横屏） |
| `Info.plist` | ATS、后台音频、方向、文件共享、本地化等 |
| `LotusPlayer.xcodeproj/` | **可直接打开的 Xcode 工程**（`project.pbxproj`、workspace、shared scheme） |
| `project.yml` | XcodeGen 工程定义（等价备份：主 target + 单测 target + scheme） |
| `Config/Local.xcconfig.example` | 可选签名配置模板（复制为 `Local.xcconfig` 后在 Xcode Configurations 挂载） |
| `Sources/Models/` | `VideoSource` / `QualityVariant` / `HistoryRecord` / `PlayerError` |
| `Sources/Services/` | M3U 解析、播放列表与历史持久化、地址校验、内置演示源、偏好键 |
| `Sources/Player/PlayerEngine.swift` | AVPlayer 封装：KVO、时间观察者、倍速、跳转、错误映射 |
| `Sources/Views/` | Tab 导航、片库、历史、设置、播放页与自定义控制层、状态视图、添加/导入表单 |
| `Resources/` | AppIcon 占位（1024 PNG）、AccentColor、LaunchBackground、隐私清单、示例 .m3u、中英文 strings |
| `Tests/` | M3U 解析与地址校验单测 |

## 功能与实现要点

- **播放能力**：`AVURLAsset` + `AVPlayer`，支持 HLS (`.m3u8`)、MP4 / MOV / M4V 等 iOS 原生可解码格式；`.fileImporter` 导入本地视频并复制进沙盒 `LocalVideos/`。
- **可配置播放列表**：内置 3 个公开演示源；支持手动添加/编辑、按分组与搜索浏览、M3U/M3U8 文本粘贴或文件导入（追加/替换）、恢复默认列表。数据落 `Application Support/playlist.json`。
- **播放控制**：播放/暂停、进度拖动（±10s）、系统音量 `MPVolumeView` + 静音、AirPlay、全屏（复用同一 `AVPlayer` 交给 `AVPlayerViewController`，播放不中断，自动获得系统全屏/画中画）、0.5×–2.0× 倍速、清晰度/备用线路切换、播放器内切换视频源。
- **状态与错误**：加载 / 缓冲中 / 失败（含恢复建议与重试）/ 空状态；错误统一由 `PlayerError.map` 从 `NSURLErrorDomain` / `AVFoundationErrorDomain` 映射，文案走 `Localizable.strings`。
- **播放历史**：本机保存最多 100 条，含进度百分比与相对时间；支持续播询问、清空、单条删除。
- **适配与无障碍**：SwiftUI 动态字体、深色模式、`accessibilityLabel/Value/Hint`、≥44pt 触控目标、iPhone/iPad 与横竖屏；中英双语资源。
- **隐私**：无账号、无网络埋点、无追踪 SDK，仅 `@AppStorage` 保存播放偏好；`PrivacyInfo.xcprivacy` 声明 `NSPrivacyAccessedAPICategoryUserDefaults / CA92.1`，`NSPrivacyCollectedDataTypes` 为空。

## 提审前必须替换的占位

1. `com.example.lotusplayer` → 真实 Bundle ID；Xcode 里配置 Team / 签名证书。
2. `Prefs.privacyPolicyURL` / `Prefs.supportURL` → 可访问的真实 URL，并在 App Store Connect 填写。
3. `Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png` 为程序生成的**占位图标**，替换为正式设计稿（无 alpha 通道、1024×1024）。
4. 内置演示源为第三方公开示例流，正式发布前核对可用性或替换为有授权的正式源；ATS `NSAllowsArbitraryLoads` 需在审核备注说明，或收敛为 `NSExceptionDomains` 白名单。
5. Apple 的 HLS 演示流在模拟器中可播放；`MPVolumeView` 系统音量滑块在**模拟器**不可用，请在真机验证。

详见 `../docs/` 下的上架材料与待补充项清单。
