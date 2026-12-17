# App Store 截图文案（Screenshot Copy）

> 规格：`store-listing/app-store/screenshot-spec.md`。6.7" 1290×2796 必传；建议同时出 6.5" 与 iPad 版本。
> 前 3 张决定转化率，按「是什么 → 能做什么 → 为什么安心」排序。所有文案必须与 App 实际界面一致，**不得出现伪造的频道名称、节目画面或第三方台标**。

## 中文（zh-Hans）

| # | 主标题（≤ 12 字） | 副标题 | 建议画面 |
|---|---|---|---|
| 1 | 你的片库，你来定义 | 添加视频地址，或导入 M3U / M3U8 播放列表 | 片库页，分组列表含 3 条内置演示源，右下角高亮「+」 |
| 2 | 常见格式，打开即播 | HLS (m3u8)、MP4、MOV、M4V 与本地视频 | 播放页，系统全屏画面 + 自定义控制层可见 |
| 3 | 播放节奏由你掌握 | 进度拖动、倍速、音量、清晰度与视频源切换 | 播放页展开倍速 / 清晰度菜单，进度条在中段 |
| 4 | 全屏与画中画 | 系统原生全屏、AirPlay 与后台播放 | 横屏播放画面 + AirPlay 路由按钮 |
| 5 | 接着上次继续看 | 播放历史本机保存，一键续播 | 历史页，含进度百分比条目；或续播弹窗 |
| 6 | 状态清楚，不猜 | 加载、缓冲、失败与空状态都有明确提示 | 错误态（含重试按钮）与空状态拼版 |
| 7 | 只留在本机的记录 | 不收集个人信息，无账号、无追踪 | 设置页（隐私说明 + 隐私政策入口） |

## English

| # | Headline | Subtitle |
|---|---|---|
| 1 | Your Library, Your Rules | Add video URLs or import M3U / M3U8 playlists |
| 2 | Plays the Formats You Have | HLS (m3u8), MP4, MOV, M4V and local files |
| 3 | Playback on Your Terms | Seek, speed, volume, quality and source switching |
| 4 | Fullscreen & Picture in Picture | Native fullscreen, AirPlay and background audio |
| 5 | Pick Up Where You Left Off | On-device history with one-tap resume |
| 6 | Clear States, No Guesswork | Loading, buffering, error and empty states |
| 7 | Your Data Stays on Device | No account, no tracking, no personal data collected |

## 出图注意

- 截图只能包含 App 真实 UI 与**你有展示授权**的示例画面；默认演示流为 Apple / Google 公开测试素材，商用展示前仍需复核。
- 不使用「最佳 / 第一 / 唯一 / 免费看全网」等绝对化或暗示盗版内容的表述。
- 中英两套截图分别上传到对应本地化；深色模式截图可作补充，但主图建议浅色以匹配商店页面。
- 可选 15–30 秒 App Preview：片库 → 点击播放 → 拖动进度与倍速 → 全屏 → 返回历史，全程使用演示源画面。

## 占位资源

`ios/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png` 为程序生成的纯色 + 播放三角形占位图标（1024×1024、无 alpha）。正式提交请替换为品牌设计稿，并按 Xcode 的 AppIcon 规格一次性导出全部尺寸或继续使用单张 1024 图。
