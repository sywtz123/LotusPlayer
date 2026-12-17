# App Store 审核备注（Review Notes）

> 提交时粘贴到 App Store Connect → 构建版本 → 「审核信息 / App Review Information」→ 备注。下方含中文版与英文版，二选一；**方括号内容必须替换为真实信息**。

## 中文版（可直接粘贴）

```
您好，感谢审核。

【应用性质】
莲影播放器是一款通用的本地视频播放工具，本身不提供、不聚合、不分发、也不打包任何视频内容或电视频道，不含第三方电视台的品牌、台标与节目单。所有视频地址均由用户自行输入或从用户自己的 M3U/M3U8 文件导入，仅保存在设备沙盒内，不会回传给开发者，也没有服务端、账号系统或内容推荐。请用户自行确保其播放的内容已获合法授权。

【审核演示】
为便于审核，App 首次启动会预置 3 条公开示例流（Apple 官方 HLS 测试流与 Google 公开 MP4 示例），可直接在「片库」中点击播放；也可在「导入播放列表 → 粘贴文本 → 载入示例模板」体验 M3U 导入。审核环境无需账号、无需登录、无需额外配置。若示例流因第三方服务调整而不可用，请通过「+」手动添加任意可访问的 HLS/MP4 地址验证播放能力。

【技术说明】
- 播放基于系统 AVFoundation/AVPlayer，支持 HLS (m3u8) 与 iOS 原生可解码的 MP4/MOV/M4V；「全屏」复用同一 AVPlayer 交给系统 AVPlayerViewController，获得系统全屏与画中画。
- UIBackgroundModes 仅含 audio，用于切后台/锁屏后继续播放当前音频。
- NSAppTransportSecurity 的 NSAllowsArbitraryLoads 用于兼容用户自行录入的 http 视频地址；App 自身不含 http 请求硬编码。如审核认为不必要，我们会收敛为 NSExceptionDomains 域名白名单后重新提审。
- 不申请相机、麦克风、定位、相册、通讯录、通知与追踪权限；无广告、无第三方分析 SDK、无应用内购买与站外支付引导。隐私清单已声明不收集任何数据类型。

【材料】
隐私政策：[替换为可访问 URL]
支持与反馈：[替换为可访问 URL]
审核联系人：[姓名 / 电话 / 邮箱]
版本 1.0.0（构建 1），最低系统 iOS 16.0，支持 iPhone 与 iPad、横竖屏、中英文界面。
```

## English version

```
Hello, and thank you for the review.

LotusPlayer is a general-purpose local video player. It does not provide, aggregate, distribute or bundle any video content, TV channels, third-party logos or program guides. Every video URL is entered by the user or imported from the user's own M3U/M3U8 file and is stored only in the app sandbox; nothing is transmitted to the developer. There is no backend, account system or content recommendation. Users are responsible for the rights to the content they play.

For review, three public sample streams (Apple's official HLS test streams and a public Google MP4 sample) are preloaded on first launch and playable directly from the Library. M3U import can be tested via Import Playlist -> Paste Text -> Load Sample Template. No account, login or extra setup is required.

Playback uses the system AVFoundation/AVPlayer (HLS m3u8 and natively decodable MP4/MOV/M4V). Fullscreen hands the same AVPlayer to the system AVPlayerViewController. UIBackgroundModes contains only "audio" to continue playback when the screen locks. NSAllowsArbitraryLoads supports user-entered http URLs; no http endpoint is hardcoded in the app, and we can switch to an NSExceptionDomains allowlist if required. The app requests no camera, microphone, location, photos, contacts, notification or tracking permission; there are no ads, analytics SDKs, in-app purchases or external payment links. The privacy manifest declares no collected data types.

Privacy Policy: [REPLACE]
Support URL: [REPLACE]
Review contact: [NAME / PHONE / EMAIL]
Version 1.0.0 (build 1), minimum iOS 16.0, iPhone and iPad, portrait/landscape, zh-Hans and English.
```

## 重点风险与应对（Guideline 对照）

| 风险点 | 条款 | 本项目的处理 |
|---|---|---|
| 被认定为 IPTV / 频道聚合类应用 | 4.5 / 5.2 | 不内置电视频道、台标、EPG；名称与图标均不含第三方品牌；默认源为官方公开测试流；描述明确「不提供内容」 |
| 内置或演示受版权保护的素材 | 5.2 / 5.2.1 | 不打包任何视频文件；示例流为公开测试用途，发布前复核授权；若无法确认则改为空列表 + 审核演示源说明 |
| 最低功能性质疑 | 4.2 | 完整播放控制、播放列表管理、导入、历史、设置、错误/空状态与本地化，非单纯网页壳 |
| ATS 全局例外 | 审核备注 | 已在备注说明用途并给出收敛为白名单的承诺 |
| 元数据夸大 / 绝对化用语 | 2.3 / 审核红线 | 描述中不含「最佳/第一/唯一」，功能陈述与代码一致 |
| 需要登录却未提供演示账号 | 2.1 | 无账号系统，备注中明确「无需账号」 |
| 隐私政策不可访问 | 5.1.1 | 占位 URL 必须替换，并在应用内「设置 → 隐私政策」提供入口 |
| 用户生成内容 / 侵权内容 | 1.2 / 5.2 | 当前版本无 UGC 上报与社区功能；若后续加入云端分享，需补举报、屏蔽与联系方式机制 |

## 引用文件「澳门莲花卫视.m3u8」的处置

用户提供的是一个标准 `#EXTM3U` 播放列表，含 `#EXTINF` 中的 `tvg-name` / `group-title` 属性，以及一条带 `token` 与 `auth_key` 参数的 HLS 地址。按已确认策略：

- **不硬编码进 App、不打包进资源**，因此不存在 token 过期导致演示失败，也不存在内置电视台名义引发的授权与商标问题。
- 解析器已按其格式实现（`tvg-name`、`group-title`、逗号后显示名、CRLF、注释、去重、无效行跳过），用户可自行通过「导入播放列表」导入该文件。
- 工程内 `ios/Resources/SamplePlaylist.m3u` 与 `BundleSources.samplePlaylist` 是**脱敏模板**，只有公开示例流，结构一致但不含任何 token。
- 若后续确需内置该频道，须补充：转播/分发授权证明、品牌使用许可、可长期有效且无鉴权过期的正式地址，并在审核备注中逐条说明；否则建议保持「用户自行导入」。
