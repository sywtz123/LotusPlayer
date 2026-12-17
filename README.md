# LotusPlayer / 莲影播放器 — 交付总览

面向 App Store 的原生 iOS 视频播放应用（SwiftUI + AVFoundation，iOS 16+，iPhone/iPad）。

> **环境边界**：本机为 Windows 11，**装不了 Xcode**（仅 macOS 版，且 macOS 许可只允许 Apple 硬件）。交付的是**可直接用 Xcode 打开的完整 iOS 工程**（`ios/LotusPlayer.xcodeproj`）+ 上架材料；真实编译、签名、Archive 与提审须在 macOS/Xcode 或云端 macOS runner 上执行，签名配置完全由使用者提供。见 `install/NO-XCODE-ON-WINDOWS.md`。

## 目录导航

| 目录 | 内容 |
|---|---|
| `ios/` | **可直接打开的 `LotusPlayer.xcodeproj`**、完整 SwiftUI 源码、`Info.plist`、`project.yml`（XcodeGen 备份描述）、`PrivacyInfo.xcprivacy`、资源占位、中英本地化、单测 |
| `install/` | **装到 iPhone 的全套链路**：[`MAC-BUILD.md`](install/MAC-BUILD.md)（自己处理签名）、[`NO-XCODE-ON-WINDOWS.md`](install/NO-XCODE-ON-WINDOWS.md)（Windows 装不了 Xcode 的替代方案）、Mac 一键打开脚本、已签名/未签名 IPA 构建脚本、Xcode 工程生成器、Bundle ID 配置脚本、云端 Xcode 验证 workflow、Windows 侧载指南 |
| `../LotusPlayer-for-Mac.zip` | 便携工程包：拷到 Mac 解压后双击 `OPEN-ON-MAC.command` 即开 |
| `docs/` | 隐私与权限说明、审核备注、截图文案、提交前检查清单、**待补充项清单**、播放列表导入指南 |
| `store-listing/` | App Store / Google Play 上架元数据、描述、关键词、截图规格、ASO 报告 |
| `ci/` | Fastlane `Fastfile` + GitHub Actions `ci.yml` |
| `i18n/` | 与工程同步的 zh-Hans / en `Localizable.strings`（112 条） |
| `checklists/` | 无障碍 / 安全 / 商业化专项审核清单 |

## 已实现功能

- 播放：HLS(m3u8) / MP4 / MOV / M4V 等 iOS 原生格式，网络地址 + 「文件」App 导入本地视频
- 可配置播放列表：内置 3 条公开演示源，添加/编辑/删除、分组、搜索、M3U/M3U8 文本或文件导入（追加/替换）、多清晰度与备用线路、恢复默认
- 播放控制：播放/暂停、进度拖动与 ±10s、系统音量 + 静音、AirPlay、系统原生全屏/画中画、0.5×–2.0× 倍速、清晰度与视频源切换
- 播放历史：本机 100 条上限、进度百分比、续播询问、清空与单条删除
- 体验：Tab 导航、加载/缓冲/错误/空状态、错误恢复建议、深色模式、动态字体、VoiceOver 标注、横竖屏与中英双语
- 隐私：无账号、无服务端、无埋点/追踪/广告，隐私清单声明不收集数据

## 快速开始（macOS，签名由你处理）

工程已附带 `.xcodeproj`，**不需要 XcodeGen、不需要先跑任何生成命令**。Mac 上先装 Xcode 15+（Mac App Store 免费），然后：

```bash
# 若从 ../LotusPlayer-for-Mac.zip 解压而来，也可双击 OPEN-ON-MAC.command 一键校验并打开
open ios/LotusPlayer.xcodeproj
# Xcode → Target LotusPlayer → Signing & Capabilities → 选自己的 Team、改 Bundle ID → 连 iPhone 点 Run
```

命令行出已签名 IPA（自动签名，Team ID 自己提供）：

```bash
TEAM_ID=ABCDE12345 bash install/build-signed.sh development   # → build/export/LotusPlayer.ipa
```

模拟器与单测无需签名：

```bash
xcodebuild -project ios/LotusPlayer.xcodeproj -scheme LotusPlayer \
  -destination 'platform=iOS Simulator,name=iPhone 15' test
```

新增/删除 Swift 文件或资源后运行 `python3 install/generate_xcodeproj.py` 重建工程引用（稳定 UUID，幂等）。完整签名与安装说明见 **`install/MAC-BUILD.md`**。

## 只想装到自己的 iPhone（Windows + 免费 Apple ID）

本机无 Xcode，不能在这台 Windows 上直接编译出可安装包。已落地的最短链路见 **`install/README.md`**：

```bash
python3 install/configure.py com.<你的拼音>.lotusplayer
mkdir -p .github/workflows && cp install/github-actions/build-unsigned-ipa.yml .github/workflows/
# 推到 GitHub → Actions 跑云构建 → 下载未签名 IPA → Sideloadly 重签侧载 → iPhone 开开发者模式并信任
```

免费账号签名 7 天有效，用 AltStore 可自动续签；本地侧载与 App Store 上架是两条独立路径。

## 提审顺序建议

1. 读 `docs/pending-items.md`，补齐账号/证书/Bundle ID/URL/图标/截图/视频源授权。
2. 按 `docs/pre-submit-checklist.md` 逐项验收（含真机功能与合规）。
3. 用 `docs/review-notes.md` 填写审核备注，`store-listing/app-store/` 填写元数据。
4. `ci/` 配好 Secrets 后出 TestFlight 构建，再提交审核。
5. 引用文件「澳门莲花卫视.m3u8」的处置与导入方法见 `docs/playlist-import-guide.md`。
