# 待补充项清单（提审前必须闭环）

> 本项目已交付完整的**文件级产物**：可直接打开的 `.xcodeproj`、源码、配置、资源占位、CI/CD、上架文案、清单与备注。
> 下列内容属于**账号 / 证书 / 真实素材 / 具体视频源 / 本机或 CI 环境**，无法由本环境生成，需你补充。

## 0. 只想「本地装到自己 iPhone」

### 0.1 自己处理签名（Mac + Xcode，当前最简）

| # | 待补充 | 说明 |
|---|---|---|
| M1 | macOS + Xcode 15+ | Xcode 需在 Mac App Store 免费安装（Windows 装不了）；打开 `ios/LotusPlayer.xcodeproj`，无需 XcodeGen |
| M2 | 你自己的 Apple 账号与 Team ID | 在 Xcode → Signing & Capabilities 选 Team，或 `TEAM_ID=... bash install/build-signed.sh development` |
| M3 | 全球唯一的 Bundle ID | `python3 install/configure.py <ID>` 同步 pbxproj / project.yml / 元数据 |
| M4 | iPhone（iOS 16+）与数据线 | Run 安装，首次需信任证书 + 开发者模式；免费账号 7 天有效 |

证书、描述文件、签名方式（自动/手动）**由你决定并自行配置**，工程不含任何账号信息。详见 **`install/MAC-BUILD.md`**。

### 0.2 无 Mac 时的备选路径（Windows + 免费 Apple ID）

这条路径**不需要**下面 A 节的付费开发者账号与分发证书，也不需要 B 节的图标/截图/隐私 URL 定稿。最小待补项：

| # | 待补充 | 说明 |
|---|---|---|
| S1 | 免费 Apple ID（建议侧载专用）+ 双重认证 | 侧载工具用它重签 |
| S2 | App 专用密码 | appleid.apple.com 生成，填到 Sideloadly |
| S3 | 全球唯一的 Bundle ID | 替换 `com.example.lotusplayer`，用 `python3 install/configure.py <ID>`（同步 `.xcodeproj`、`project.yml`、元数据） |
| S4 | GitHub 账号与仓库 | 跑 `install/github-actions/build-unsigned-ipa.yml` 云构建未签名 IPA |
| S5 | Windows 上的 Sideloadly + iTunes、iPhone（iOS 16+）与数据线 | 重签侧载、开启开发者模式与信任证书 |
| S6 | 自己有权使用的视频源 / 播放列表 | 装好后通过「导入播放列表」自行导入 |
| S7 | 7 天重签机制 | 手动重侧载或 AltStore 自动续签 |

完整逐步操作见 **`install/README.md`**；Xcode 工程、云构建脚本 `install/build-unsigned-ipa.sh`、签名构建脚本 `install/build-signed.sh`、工程生成器 `install/generate_xcodeproj.py` 与 Bundle ID 配置脚本 `install/configure.py` 已随工程提供。

> A / B / C / D 各节是「提交 App Store」路径才需要闭环的项，与本地侧载互不冲突。

## A. 账号与证书（阻断）

| # | 待补充 | 用在哪里 | 获取方式 |
|---|---|---|---|
| A1 | Apple Developer Program 账号（个人/组织，年费） | 签名、App Store Connect、TestFlight | developer.apple.com 注册并完成付费与（组织需）邓白氏码验证 |
| A2 | Team ID / Development Team | Xcode Signing & Capabilities、命令行 `TEAM_ID`（不写入仓库） | 开发者后台 Membership |
| A3 | Apple Distribution 证书 + App Store Provisioning Profile | Archive 上传 | Xcode Automatic Signing 或 Fastlane Match；**私钥不要提供给我，也不要提交仓库** |
| A4 | App Store Connect API Key（`.p8` + Key ID + Issuer ID） | `ci/fastlane/Fastfile` 的 CI 上传 | App Store Connect → 用户和访问 → 密钥；私钥只放 CI Secrets |
| A5 | 真实 Bundle ID（替换 `com.example.lotusplayer`） | `.xcodeproj`、`project.yml`、Xcode、App Store Connect 一致 | 后台注册，格式 `com.<你的域名>.<app>`；`configure.py` 可一次改全 |
| A6 | 审核联系人姓名 / 电话 / 邮箱 | 审核信息备注 | `docs/review-notes.md` 中的方括号占位 |

## B. 真实素材与 URL（阻断）

| # | 待补充 | 当前占位 | 要求 |
|---|---|---|---|
| B1 | 隐私政策页可访问 URL | `https://example.com/privacy`（`Prefs.privacyPolicyURL`） | 用 `docs/privacy-and-permissions.md` 第五节正文建页；App 内设置页入口也要同步 |
| B2 | 支持与反馈 URL / 邮箱 | `https://example.com/support` | 可访问、可接收反馈 |
| B3 | 正式 App 图标 | 程序生成的 1024 PNG 占位 | 1024×1024、无 alpha、无圆角，品牌设计稿 |
| B4 | 正式截图 / App Preview | 0 张，只有文案与规格 | 见 `docs/screenshot-copy.md`，6.7" 必传 |
| B5 | 中英元数据定稿、关键词复核 | 已给草稿 | 关键词 ≤100 字符，不含竞品/第三方品牌 |
| B6 | 版权声明、年龄分级问卷 | 建议 4+ | 后台如实填写 |
| B7 | 应用名称可用性 | 「莲影播放器」/ LotusPlayer | 在 App Store Connect 检查重名/商标冲突 |

## C. 具体视频源 / 内容授权（阻断或需决策）

| # | 待补充 | 说明 |
|---|---|---|
| C1 | 正式视频源地址（如需内置） | 当前仅内置 3 条**公开示例流**（Apple 官方 HLS 测试流 ×2、Google 公开 MP4 ×1）。正式发布请替换为有播放/转播授权、长期有效、不含临时 token 的 HTTPS 地址 |
| C2 | 示例流可用性与展示授权复核 | 第三方公开测试流可能调整；商用截图/预览视频若出现其画面，需确认可公开展示 |
| C3 | 引用的「澳门莲花卫视.m3u8」 | **未内置**。该文件含 `token` 与 `auth_key`（会过期），且为电视台直播流 |
| C4 | 若决定内置该频道 | 需补：① 转播/分发授权证明 ② 品牌与台标使用许可 ③ 无鉴权过期的正式地址 ④ 审核备注逐条说明（见 `docs/review-notes.md`）。否则保持「用户自行导入」 |
| C5 | ATS 决策 | 当前 `NSAllowsArbitraryLoads = true` 为兼容用户自录 http 源。若审核不接受，需提供域名白名单并改为 `NSExceptionDomains` |
| C6 | 用户自配源的合法性提示 | 已在描述与备注写明「请仅播放有权访问的内容」；若后续加入云端分享，还需 UGC 举报/屏蔽与联系方式机制（Guideline 1.2） |

## D. 本机 / CI 环境（非阻断，但构建必需）

| # | 待补充 | 说明 |
|---|---|---|
| D1 | macOS + Xcode 15+ + iOS 16 SDK | 本机无 Xcode，无法编译/打包/提审；`.xcodeproj` 已随仓库交付，无需生成 |
| D2 | Fastlane（上架 CI 用） | `brew install fastlane`；XcodeGen 仅在 `.xcodeproj` 缺失时才需要 |
| D3 | 真机（iPhone + iPad） | 验证系统音量滑块、AirPlay、画中画、后台音频、横屏（模拟器无法验证） |
| D4 | GitHub Secrets | `FASTLANE_APPLE_ID`、`FASTLANE_PASSWORD`（建议换 API Key）、`MATCH_PASSWORD`、`IOS_SCHEME=LotusPlayer` |
| D5 | Match 证书仓库 | `ci/fastlane/Fastfile` 的 `match(type:"appstore", readonly:true)` 依赖 |
| D6 | 崩溃监控（可选） | 当前未接 Crashlytics/Bugly；如接入需同步更新隐私清单与隐私问答 |

## E. 明确不在本环境可完成

- 真实编译、Archive 出 IPA、上传构建、TestFlight 分发、提交审核与 Resolution Center 回复。
- 生成 Apple 证书/私钥、注册 Bundle ID、缴纳开发者年费。
- 产出真实截图/预览视频（需真机或模拟器运行 App 后截屏）。
- 提供任何视频内容的版权或转播授权。
