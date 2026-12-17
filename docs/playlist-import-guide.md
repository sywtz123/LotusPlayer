# 播放列表导入指南（含引用文件说明）

## 1. 引用文件解析

`C:\Users\sywtz\Downloads\澳门莲花卫视.m3u8` 是一个**单条目的 M3U 播放列表文本**（不是视频文件），结构如下：

```
#EXTM3U
#EXTINF:-1 tvg-name="澳门莲花卫视" group-title="港澳",澳门莲花卫视
https://<域名>/live/<id>.m3u8?token=...&auth_key=...
```

- `#EXTM3U`：M3U 头
- `#EXTINF:-1 tvg-name="..." group-title="...",显示名`：时长 -1 表示直播；`group-title` 用作分组；逗号后是列表显示名
- 第 3 行：HLS 媒体地址，带 `token` 与 `auth_key` 临时鉴权参数

M3UParser 已按此格式实现：`Sources/Services/M3UParser.swift`（支持 tvg-name / group-title、逗号后显示名、CRLF、注释、去重、无效行跳过，并自动把 `.m3u8` 条目标记为直播）。

## 2. 为什么没有内置

按已确认的策略「仅作占位 + 可配置导入」：

1. `token` / `auth_key` 会过期，内置必然造成演示与审核阶段播放失败；
2. 内置电视台直播流涉及内容转播授权与品牌使用（App Store Guideline 4.5 / 5.2），需额外证明材料；
3. 用户诉求是「可配置的视频源/播放列表」，导入能力比硬编码一条地址更符合要求。

因此该文件的地址**未写入任何源码、资源或配置**。

## 3. 用户如何导入自己的 .m3u8 列表

在 App 中：

1. 片库页右上角「导入」按钮 → `导入播放列表`
2. 「选择文件」→ 通过系统文件选择器选择 `.m3u` / `.m3u8` / `.txt` 文件（Info.plist 已开启 `LSSupportsOpeningDocumentsInPlace` 与 `UIFileSharingEnabled`，也可从「文件」App 直接打开）
3. 或切到「粘贴文本」，把列表内容粘贴进文本框；「载入示例模板」可填入脱敏结构样例
4. 查看「解析到 N 个视频源」与「已忽略 N 行无效内容」，选择「追加到现有列表」或「替换现有列表」
5. 点「导入」，返回片库即可按 `group-title` 分组浏览并播放

也可在片库页「+」手动添加：填写名称、地址、分组，勾选「直播流」，并可追加多条「清晰度 / 备用线路」。

## 4. 脱敏模板

- `ios/Resources/SamplePlaylist.m3u`（随工程资源提供）
- `Sources/Services/BundleSources.swift` 中的 `samplePlaylist` 常量（App 内「载入示例模板」按钮）

两者只含公开示例流地址，结构与引用文件一致，**不含任何 token / auth_key**。

## 5. 注意事项

- 直播流会禁用进度拖动与倍速（AVPlayer 对无时长流不支持）。
- `http://` 地址依赖 ATS 例外；建议尽量使用 HTTPS。
- 带鉴权参数的地址属于用户自有凭据，App 只在本机 JSON 中保存，不解析、不缓存、不上传。
- 导入只做文本解析，不下载媒体内容；播放时才由 AVFoundation 发起请求。
