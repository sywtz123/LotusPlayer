# 把莲影播放器装到你的 iPhone（Windows + 免费 Apple ID）

> **有 Mac / 想自己处理签名？优先看 [`MAC-BUILD.md`](MAC-BUILD.md)**：工程已附带可直接打开的 `ios/LotusPlayer.xcodeproj`，
> 在 Xcode 的 Signing & Capabilities 选自己的 Team，连上 iPhone 点 Run 即可；也可用 `TEAM_ID=... bash install/build-signed.sh development` 导出已签名 IPA。
> 本文是**没有 Mac** 时的备选路径。
>
> 其他场景：[`NO-XCODE-ON-WINDOWS.md`](NO-XCODE-ON-WINDOWS.md) 解释「这台 Windows 为什么装不了 Xcode」，并给出 `LotusPlayer-for-Mac.zip` 便携包与 **云端 Xcode 验证 workflow**（`install/github-actions/verify-xcode-project.yml`，用 GitHub 的 macOS runner 真实编译这份工程，无需签名）。

> **结论**：这台 Windows 没有 Xcode，无法直接编译 iOS 应用，也不能凭空生成一个已签名的 IPA。
> 可行且最短的路径是：
> 免费账号签名有效期 **7 天**，到期需重签（AltStore 可自动续签）。这条路径只能自用，不能上架 App Store。

## 全流程一览

| 步骤 | 在哪做 | 产物 |
|---|---|---|
| 1. 换成唯一 Bundle ID | Windows 本机 | 同步修改 `.xcodeproj`、`ios/project.yml` 与上架元数据 |
| 2. 推送到 GitHub 并跑云构建 | GitHub 网页 | `LotusPlayer-unsigned.ipa`（artifact） |
| 3. 用 Apple ID 重签并侧载 | Windows + Sideloadly | iPhone 上的「莲影播放器」 |
| 4. 开启开发者模式 / 信任证书 | iPhone | 可正常启动 |
| 5. 导入你自己的播放列表 | iPhone | 可播放的视频源 |

---

## 0. 准备清单

- [ ] **免费 Apple ID + 双重认证**。建议单独注册一个「侧载专用」Apple ID，不要用主力账号。
- [ ] 记下该 Apple ID 的**完整邮箱格式**（在 <https://appleid.apple.com> 查看登录邮箱）。手机号注册的 ID 在 Sideloadly 里必须填邮箱，填手机号会报 `Login failed: 404`。
- [ ] **GitHub 账号**与一个仓库（私有仓库也可以；`macos-26-intel` runner 公开仓库免费，私有仓库有月度分钟额度，构建一次约 5–10 分钟）。
- [ ] Windows 安装 [Sideloadly](https://sideloadly.io/) + **苹果官网桌面版 iTunes**（不要用 Microsoft Store 版，避免设备驱动缺失）；官网还要求装 **iCloud 网页版**，若报 anisette/Guru Meditation 错误，可在 Sideloadly 高级选项里切换 Anisette 本地/远程模式代替。
- [ ] iPhone 系统 **iOS 16.0 或以上**（工程最低部署目标），原装或可传数据的 USB 线。
- [ ] 长期自用建议再装 [AltStore](https://altstore.io/) + AltServer（自动续签，见第 4 节）。

---

## 1. 换掉占位 Bundle ID（必做，否则签名必失败）

免费账号签名时 Bundle ID 需在 Apple 全球唯一，`com.example.lotusplayer` 一定会被占用。在 **Git Bash** 中执行：

```bash
cd "C:/Users/sywtz/WorkBuddy/2026-12-17-10-26-00/LotusPlayer"
python3 install/configure.py com.zhangsan.lotusplayer
mkdir -p .github/workflows
cp install/github-actions/build-unsigned-ipa.yml .github/workflows/
```

把 `com.zhangsan.lotusplayer` 换成与你相关、别人不会用的 ID（字母/数字/点，至少三段，例如 `com.<姓名拼音>.lotusplayer`）。若提示找不到 `python3`，把命令里的 `python3` 换成 `python`。脚本会同步改 `ios/LotusPlayer.xcodeproj/project.pbxproj`（主 target 与测试 target）、`ios/project.yml` 以及上架元数据里的占位 ID。**记住这个值**，第 2 步和第 3 步要用。

## 2. GitHub 云构建出未签名 IPA

```bash
git init
git branch -M main
git add .
git commit -m "LotusPlayer initial"
git remote add origin https://github.com/<你的用户名>/<仓库名>.git
git push -u origin main
```

> 仓库根目录就是 `LotusPlayer/`，这样 `install/` 与 `.github/workflows/` 的路径才与 workflow 一致。

然后在 GitHub 网页：**Actions → build-unsigned-ipa → Run workflow**，在 `bundle_id` 输入框填**和第 1 步完全相同**的 ID，运行。workflow 会：

1. 使用仓库附带的 `ios/LotusPlayer.xcodeproj`（仅当工程缺失时才自动 `brew install xcodegen` 重新生成）
2. `python3 install/configure.py <bundle_id>`
3. `bash install/build-unsigned-ipa.sh` → `xcodebuild ... CODE_SIGNING_ALLOWED=NO clean archive` → 把 `.app` 装进 `Payload/` 打成 IPA
4. 上传 artifact `LotusPlayer-unsigned-ipa`（保留 14 天）

构建成功后在 Actions 运行页底部下载 artifact，解压得到 **`LotusPlayer-unsigned.ipa`**。

> ✅ **本环境已代跑通**：GitHub 账号 `sywtz123/LotusPlayer` 已完成授权（含 `workflow` scope），
> Run [50012153452](https://github.com/sywtz123/LotusPlayer/actions/runs/50012153452) 于 macOS 26.7.3 / Xcode 26.6 上构建成功，
> 产物已下载到 `build/LotusPlayer-unsigned.ipa`（约 367 KB，未签名，Bundle ID `com.sywtz123.lotusplayer`，最低 iOS 16.0）。
> 以后要重跑（例如换了 Bundle ID）：`bash install/run-cloud-ipa.sh [你的BundleID]`，会自动触发、等待并下载 IPA。
> 若 `configure.py` 在本地没执行过也没关系——workflow 会在云端 runner 内用 `bundle_id` 替换占位 ID，本地工程保持占位值即可。

> ⚠️ 这是**未签名**包，直接双击或用普通工具安装一定失败；必须经第 3 步重签。
> 如果你手上有 Mac，也可直接在本机跑 `bash install/build-unsigned-ipa.sh`，跳过 GitHub。

## 3. 用 Sideloadly 重签并侧载（爱思助手卡 P12 时的首选）

1. iPhone 用数据线连上 Windows，手机上点「信任此电脑」并输锁屏密码，保持解锁；Sideloadly 左上角应自动显示设备名与 UDID。
2. 打开 Sideloadly → 把 **`LotusPlayer-unsigned.ipa`（原包，367 KB）** 拖到 IPA 栏 → Apple ID 栏填**完整邮箱**（不是手机号 `13632878028`，也不是爱思要求的 `86` 前缀）→ 点 **Start**。
3. 弹出密码框时填 **Apple ID 账号密码**（Sideloadly 明确**不支持 App 专用密码**）。开了双重认证时，手机会弹 6 位验证码，**直接接在密码后面输入**（例如 `密码123456`），没有单独的验证码输入框。
4. 等进度走到 `Installing: 100% Complete / Done`。Sideloadly 会在 Apple ID 设备列表里显示成一台 `MacBookPro18,1`，这是正常现象，不需要你真的有 Mac。
5. iPhone 上：**设置 → 通用 → VPN 与设备管理 → 点你的 Apple ID → 信任**。
6. **iOS 16+ 必做**：设置 → 隐私与安全性 → **开发者模式** → 开启 → 按提示重启 → 重启后确认开启（这个开关要在第一次成功装上签名 App 之后才会出现）。
7. 回到桌面打开「莲影播放器」。先点片库里 3 条内置演示源之一，验证 HLS 播放、进度、倍速、全屏是否正常。

> Sideloadly 常见报错：`Guru Meditation` / `Failed to obtain anisette` → 高级选项里把 **Anisette 本地/远程模式互相切换**后重启 Sideloadly；`Login failed: 404` → Apple ID 填了手机号，换成邮箱；`0xe800801c No code signature found` → Apple ID 栏留空导致跳过签名；识别不到设备 → 重装官网版 iTunes、重启 Apple Mobile Device Service、换原装线。

## 4. 7 天过期怎么办

| 方案 | 做法 | 适合 |
|---|---|---|
| 手动重签 | 用**同一个 Bundle ID** 再跑一次 Sideloadly 覆盖安装，沙盒数据（播放列表、历史）会保留 | 偶尔用 |
| AltStore 自动续签（推荐长期） | Windows 常驻 AltServer，iPhone 与电脑同 Wi-Fi；用 AltStore → My Apps → `+` 选择 IPA 安装，之后自动后台续签 | 长期自用 |
| 免除限制 | 加入 Apple Developer Program 后走 TestFlight / Ad Hoc | 想长期稳定、多台设备 |

## 5. 装好后导入你自己的播放列表

App **没有内置任何电视频道**（见 `../docs/playlist-import-guide.md`）。要用你引用的 `澳门莲花卫视.m3u8`：

1. 把该文件从电脑传到 iPhone 的「文件」App（微信文件传输、邮件附件、隔空投送均可），或直接在手机上看文件内容并全选复制。
2. App 内：**片库 → 右上「导入」→ 选择文件**（选中该 .m3u8）/ 或 **粘贴文本**（把内容粘进去）。
3. 确认「解析到 N 个视频源」→ 选「追加到现有列表」→ 导入 → 返回片库即可看到 `港澳` 分组的条目。

> 该地址带 `token` 与 `auth_key`，**会过期**。过期时 App 会显示「视频源不可用 / 该地址可能已过期或无播放权限」，换一条有效地址即可。工程内的 `ios/Resources/SamplePlaylist.m3u` 是脱敏模板，结构相同、不含 token。

## 6. 排错

| 症状 | 原因 | 处理 |
|---|---|---|
| `Failed to register bundle identifier` | Bundle ID 已被别人占用 | 换更独特的 ID，重跑 `configure.py` 并重新构建 |
| Sideloadly 报签名/证书错误 | App 专用密码错误、风控或 anisette 问题 | 重新生成 App 专用密码、确认双重认证、重启 Sideloadly |
| 装上一闪退 / 提示「不受信任的开发者」 | 未信任证书或开发者模式未开 | 按 3.4 / 3.5 两步补全 |
| 7 天后图标变暗打不开 | 免费签名过期 | 同 ID 重新侧载，或换 AltStore |
| 云构建 `xcodegen: command not found` | 工程文件缺失且 XcodeGen 安装失败 | 确认仓库包含 `ios/LotusPlayer.xcodeproj`；或本地先跑 `python3 install/generate_xcodeproj.py` |
| 上传后 artifact 为空 | `build/LotusPlayer-unsigned.ipa` 未生成 | 看构建日志的 `xcodebuild archive` 报错，通常是 scheme 或路径问题 |
| 后台 / 锁屏播放不生效 | 免费账号 profile 不含后台音频 entitlement | 侧载固有限制，前台播放不受影响 |
| 导入后播放失败 | token 过期、地址失效或网络不通 | 换有效地址；`Info.plist` 已允许 http 源 |
| 爱思助手「签名失败：P12证书生成失败」 | **Apple ID 证书申请阶段失败，与 IPA 包无关**：手机号 ID 未加 `86`、系统代理、anisette/证书缓存过期、免费账号开发证书已达 2 个上限 | 手机号 ID 前加 `86`（如 `8613632878028`）；关闭电脑系统代理；删除 `C:\ProgramData\i4\i4tools\ipasign` 下的 `adi` 与 `cnf` 让缓存重建；先在 appleid.apple.com / iCloud 登录一次；iTunes 更新到最新；同时勾选 IPA 与 Apple ID 再点开始签名；仍失败换一个 Apple ID |
| 爱思助手「签名失败，错误码 44 / 45」 | 官方说明是 IPA 包架构问题或包内含非法字符（中文字符）；手工 `zip` 打包带 0 字节目录项、无 `_CodeSignature`、非 ASCII 显示名都可能触发 | **改用 `build/LotusPlayer-tool.ipa`**：ad-hoc 预签（含 `LC_CODE_SIGNATURE`/`CodeResources`）、`CFBundleDisplayName` 改 ASCII、版本号规范化为 1.0.0、打包用 `zip -D` 去掉目录项；仍无证书/描述文件，需爱思用自己 Apple ID 重签 |
| 爱思助手「证书申请失败 / get XcodeToken / 401 / 434 / get teams err」 | Apple ID 账号密码、双重认证、anisette 会话或代理问题 | 用该 Apple ID 在苹果官网账户页/iCloud 登录一次；删除 `C:\ProgramData\i4\i4tools\ipasign` 下的 `adi` 与 `cnf` 文件夹；**关闭电脑的系统代理/代理软件**；iTunes 更新到最新版；手机号作 ID 时前面加 `86` |
| 爱思助手「get anisettedata failed / 启动证书申请进程失败」 | 公司/校园网、杀毒软件拦截证书申请进程 | 换家庭网络或手机热点；退出杀软后重启电脑重试 |
| 爱思助手「签名数量已达上限」 | 每个 Apple ID 7 天内最多签 10 个安装包 | 换 Apple ID 或 7 天后再试 |
| 爱思签名成功但装不上 | 签名时绑定的设备标识与当前设备不一致 | 签名时选当前 iPhone 的 UDID；签名完需「打开已签名 IPA 位置」→ 双击用爱思安装 |

## 7. 与「上架 App Store」的关系

本地侧载、Mac/Xcode 自行签名、上架 App Store 是**三条独立路径**，共用同一套源码与同一个 `.xcodeproj`。`../store-listing/`、`../docs/pre-submit-checklist.md`、`../ci/` 是给付费开发者账号走 App Store / TestFlight 用的，本次侧载用不到，可原样保留。等以后有了付费账号，只需在 Xcode 里选 Team（`CODE_SIGN_STYLE` 已是 `Automatic`），或执行 `TEAM_ID=... bash install/build-signed.sh app-store`，即可复用同一套工程提审；详见 [`MAC-BUILD.md`](MAC-BUILD.md)。

## 8. 本环境无法代做的部分

- 在这台 Windows 上编译、签名，或生成可直接安装的**已签名** IPA（云端 Xcode 编译与未签名 IPA 已由本环境代跑通）。
- 代你登录 Apple ID、生成 App 专用密码、在 Sideloadly 点 Start、在 iPhone 上点信任证书与开启开发者模式。
- 提供任何视频内容的版权或转播授权；播放列表由你自己导入。
