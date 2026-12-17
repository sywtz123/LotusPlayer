# 提交前检查清单（App Store）

> 按「阻断项 → 功能 → 合规 → 素材 → 构建 → 提交」顺序执行。阻断项未完成**不要**点「提交审核」。
> 依据：App Store Review Guidelines + `references/release-checklist.md` + `checklists/` 下三份专项清单。

## 0. 阻断项（缺一不可）

- [ ] Apple Developer Program 账号已付费开通（个人/组织，年费）
- [ ] App Store Connect 已创建 App 记录，`com.example.lotusplayer` 已替换为**真实 Bundle ID**，且与 Xcode / `project.yml` 一致
- [ ] Xcode Signing & Capabilities 已选 Team，Distribution 证书与 Provisioning Profile 有效（推荐 Fastlane Match 统一托管）
- [ ] `Prefs.privacyPolicyURL` 与 `supportURL` 已替换为**可公开访问**的真实 URL，App 内「设置 → 隐私政策」可打开
- [ ] App Store Connect 已填写隐私政策 URL、支持 URL、审核联系人（姓名/电话/邮箱）
- [ ] 1024×1024 正式 App 图标已替换占位图，**无 alpha 通道、无圆角**
- [ ] 6.7" 截图至少 1 张（建议 7 张，见 `docs/screenshot-copy.md`），文案与实际 UI 一致
- [ ] 已确认内置演示流可访问且有展示/使用授权；否则改为空列表并在审核备注给出可用测试源

## 1. 工程与构建

- [ ] macOS 上执行 `xcodegen generate`，工程可打开、无缺失文件引用
- [ ] `xcodebuild -scheme LotusPlayer ... test` 单测全绿（`Tests/ParserTests.swift`）
- [ ] Debug/Release 均无编译错误与警告；`DEVELOPMENT_TEAM` 未硬编码进仓库
- [ ] `MARKETING_VERSION = 1.0.0`、`CURRENT_PROJECT_VERSION = 1`，与 App Store Connect 版本号一致
- [ ] Deployment Target iOS 16.0；iPhone / iPad 双向界面与横竖屏已真机验证
- [ ] Product → Archive → Distribute → App Store Connect 上传成功，构建版本在后台显示为可选取
- [ ] `ITSAppUsesNonExemptEncryption = false` 与实际情况一致（仅用系统 HTTPS/AVFoundation，未用自有加密）

## 2. 功能验收（真机，模拟器无法验证音量/画中画）

- [ ] HLS (m3u8) 与 MP4 网络源可播；从「文件」导入的本地 MP4/MOV 可播
- [ ] 播放/暂停、进度拖动、±10 秒、音量滑块与静音、AirPlay、全屏、画中画、0.5×–2.0× 倍速
- [ ] 清晰度 / 备用线路切换、播放器内切换视频源，切换后不出现黑屏或双份音频
- [ ] 直播流：进度拖动与倍速被禁用，显示「直播」标识
- [ ] 播放历史生成、续播询问、清空与单条删除；卸载重装后本机数据清空
- [ ] 添加/编辑/删除视频源、搜索与分组、M3U 文本与文件导入（追加/替换）、恢复默认列表
- [ ] 空状态 / 加载 / 缓冲 / 无效地址 / 断网 / 403 过期地址 / 格式不支持 六类状态提示正确且有恢复路径
- [ ] 深色模式、动态字体（最大字号）、VoiceOver 朗读、44pt 触控目标、中英切换

## 3. 合规与隐私

- [ ] `PrivacyInfo.xcprivacy` 与实际 API 使用一致（UserDefaults / CA92.1；`NSPrivacyCollectedDataTypes` 为空）
- [ ] App Store Connect「App 隐私」勾选「不收集数据」，与 `docs/privacy-and-permissions.md` 一致
- [ ] 无 `NS*UsageDescription` 冗余权限描述；无相机/麦克风/定位/相册/通知/追踪申请
- [ ] `UIBackgroundModes` 仅 `audio`，后台播放已验证且无其他后台能力
- [ ] ATS `NSAllowsArbitraryLoads` 已在审核备注说明理由，或已收敛为 `NSExceptionDomains` 白名单
- [ ] 无第三方商标、台标、节目名称、明星肖像；应用名/图标/关键词均不含第三方品牌
- [ ] 描述无绝对化用语、无「免费看全网」等暗示盗版的表述（Guideline 5.2 / 2.3）
- [ ] 无 IAP、无广告、无站外支付引导；如后续加入订阅，须走 StoreKit 并补 `checklists/checklist-commercialization.md`
- [ ] 年龄分级问卷如实填写（无内置不良内容，建议 4+）
- [ ] 代码与配置中无硬编码 token / auth_key / 私钥 / 证书明文

## 4. 上架素材与元数据

- [ ] 名称「莲影播放器」、副标题「自定义视频源与播放列表」、分类娱乐（次要工具）
- [ ] 描述使用 `store-listing/app-store/description.txt`，关键词见 `keywords.txt`（≤100 字符，不含竞品名）
- [ ] 中英两套本地化元数据、截图文案均已上传
- [ ] 审核备注使用 `docs/review-notes.md`，占位符全部替换
- [ ] 定价（免费）、 availability 地区、年龄分级、版权声明（开发者）已填
- [ ] 「此版本的新增内容」与首发现状一致

## 5. CI/CD（可选但推荐）

- [ ] `ci/.github/workflows/ci.yml` 与 `ci/fastlane/Fastfile` 的 `IOS_SCHEME` 设为 `LotusPlayer`
- [ ] GitHub Secrets：`FASTLANE_APPLE_ID`、`FASTLANE_PASSWORD`（建议改 App Store Connect API Key）、`MATCH_PASSWORD`、`IOS_SCHEME` 已配置
- [ ] Match 证书仓库已建，`match(type:"appstore", readonly:true)` 可拉取签名材料
- [ ] TestFlight 内部/外部测试通过后再提交审核

## 6. 提交与灰度

- [ ] 提交前用 TestFlight 跑一轮，确认无启动崩溃、无审核态异常
- [ ] 提交审核 → Resolution Center 若被拒，按条款逐条回复并附截图/说明
- [ ] 过审后优先「手动发布」，先 10% 分阶段发布或用功能开关观察崩溃与播放成功率
- [ ] 保留回滚版本（上一个已过审构建），异常时可下架/回退

## 常见被拒情形（提前自查）

| 情形 | 触发条款 | 本项目预防 |
|---|---|---|
| 被认为是「仅封装网页/无足够功能」 | 4.2 | 完整播放器 + 列表/历史/设置/错误态/本地化 |
| 内置未授权电视频道 | 4.5 / 5.2 | 不内置频道，用户自行导入，备注明确 |
| ATS 全局例外无说明 | 审核信息 | 备注说明 + 可收敛白名单 |
| 隐私政策链接 404 | 5.1.1 | 占位 URL 已列为阻断项 |
| 需要登录却无演示账号 | 2.1 | 无账号系统 |
| 元数据夸大 / 关键词堆砌竞品名 | 2.3 | 描述与关键词已按红线核对 |
