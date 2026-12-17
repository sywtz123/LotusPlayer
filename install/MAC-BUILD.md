# 在 Mac 上打开、签名并装到 iPhone（签名完全由你处理）

> **现在交付的是可直接双击打开的 Xcode 工程**：`ios/LotusPlayer.xcodeproj`。
> 工程已包含 `App` 与 `LotusPlayerTests` 两个 target、shared scheme、全部 21 个 Swift 文件与资源引用、构建设置与 `Info.plist`。
> **工程里没有任何 Apple 账号、Team ID、证书或描述文件**：`CODE_SIGN_STYLE = Automatic`，`DEVELOPMENT_TEAM` 刻意留空，签名由你在 Xcode 或命令行提供。
> 本机（Windows）无 Xcode，无法替你完成真实编译与签名；这一步在 Mac 上完成。
>
> **前提：Mac 上需先装 Xcode 15+**（Mac App Store 免费，约 20–40 GB）。Xcode 只有 macOS 版；如果你现在还在 Windows 上，先读 [`NO-XCODE-ON-WINDOWS.md`](NO-XCODE-ON-WINDOWS.md)——那里提供 `LotusPlayer-for-Mac.zip` 便携包、双击打开入口与云端 Xcode 验证方案。

---

## 1. 最快路径：Xcode 图形界面（推荐）

1. 把整个 `LotusPlayer/` 目录拷到 Mac（可直接用 `../LotusPlayer-for-Mac.zip` 解压），双击工程根目录的 **`OPEN-ON-MAC.command`** 自动校验并打开，或直接双击 `ios/LotusPlayer.xcodeproj`（Xcode 15+，iOS 16 SDK）。命令行等价于 `bash install/open-on-mac.sh`，加 `--build` / `--test` 可顺带模拟器构建与单测（均无需签名）。
2. 左侧选中工程 `LotusPlayer` → target **LotusPlayer** → **Signing & Capabilities**：
   - 勾选 **Automatically manage signing**；
   - **Team** 下拉选你自己的 Apple 账号（Xcode → Settings → Accounts 里登录；个人免费 Apple ID 也可，Team 显示为 `Your Name (Personal Team)`）；
   - **Bundle Identifier** 把 `com.example.lotusplayer` 换成全球唯一的 ID，例如 `com.zhangsan.lotusplayer`。
3. iPhone 用数据线连接，手机上点「信任此电脑」，Xcode 顶部运行目标选你的设备。
4. 点 **▶ Run**（或 `⌘R`）。首次会提示在钥匙串中生成开发证书，允许即可。
5. 手机首次启动若提示「不受信任的开发者」：**设置 → 通用 → VPN 与设备管理 → 你的 Apple ID → 信任**；iOS 16+ 还要 **设置 → 隐私与安全性 → 开发者模式** 开启并重启。

> 选 Team 后 Xcode 会把 `DEVELOPMENT_TEAM` 写进 `project.pbxproj`，属你的本地改动；`.gitignore` 已忽略 `xcuserdata/`，但提交前请留意不要把 Team ID 推到公开仓库（不影响构建，只是隐私）。

Bundle ID 冲突排查：若 Xcode 报 `Failed to register bundle identifier`，说明该 ID 已被占用，换一个更独特的即可。想让 `project.yml`、上架元数据与 Xcode 三处一致，用 `python3 install/configure.py <ID>` 一次改完（会同步改 pbxproj）。

## 2. 命令行：自动签名 + 导出已签名 IPA

```bash
cd LotusPlayer
TEAM_ID=ABCDE12345 bash install/build-signed.sh development
# 产物: build/export/LotusPlayer.ipa（已签名，可直接安装）
```

`TEAM_ID` 是 10 位 Team ID，在 Xcode → Settings → Accounts → 选中 Team → **Team ID**，或 developer.apple.com → Membership 查看。脚本做两件事：

1. `xcodebuild ... clean archive`，传 `CODE_SIGN_STYLE=Automatic`、`DEVELOPMENT_TEAM`、`-allowProvisioningUpdates`；
2. 生成 `build/ExportOptions.plist` 并 `xcodebuild -exportArchive` 导出 IPA。

第一个参数决定导出方式：

| 参数 | 用途 | 安装方式 |
|---|---|---|
| `development`（默认） | 开发/自用，装到已注册的设备 | Xcode Devices 面板 / Apple Configurator / Finder 拖入 |
| `ad-hoc` | 分发给登记 UDID 的设备 | 同上，或内部分发服务 |
| `app-store` | 上传 App Store Connect / TestFlight | Xcode Organizer → Distribute，或 Transporter 上传 |
| `enterprise` | 企业内部分发（需企业账号） | 企业分发渠道 |

可选环境变量：`BUNDLE_ID`（默认读 pbxproj 当前值）、`CONFIGURATION`（默认 `Release`）。

## 3. 命令行：手动签名（你自己管理证书与描述文件）

```bash
SIGNING_MODE=manual \
TEAM_ID=ABCDE12345 \
CODE_SIGN_IDENTITY="iPhone Distribution" \
PROVISIONING_PROFILE_SPECIFIER="My Ad Hoc Profile" \
bash install/build-signed.sh ad-hoc
```

此时脚本用 `CODE_SIGN_STYLE=Manual`，并把 `<Bundle ID> -> <描述文件名>` 写进 ExportOptions 的 `provisioningProfiles`。`CODE_SIGN_IDENTITY` 可用 `Apple Development` / `iPhone Developer` / `iPhone Distribution`，以你钥匙串里的证书为准。

也可以用 xcconfig 集中管理签名：把 `ios/Config/Local.xcconfig.example` 复制为 `ios/Config/Local.xcconfig`（已被 `.gitignore` 忽略），填写后在 Xcode → PROJECT `LotusPlayer` → **Info → Configurations** 里把 Debug/Release 挂到该文件。工程默认**不引用**任何 xcconfig，避免出现缺失文件警告。

## 4. 不签名也能做的事（模拟器 / 单测）

模拟器构建不需要任何签名配置：

```bash
xcodebuild -project ios/LotusPlayer.xcodeproj -scheme LotusPlayer \
  -destination 'platform=iOS Simulator,name=iPhone 15' build
xcodebuild -project ios/LotusPlayer.xcodeproj -scheme LotusPlayer \
  -destination 'platform=iOS Simulator,name=iPhone 15' test
```

真机上必须验证的项：系统音量滑块（`MPVolumeView` 在模拟器不可用）、AirPlay、画中画、后台/锁屏音频、横竖屏切换。

## 5. 安装已签名 IPA 到 iPhone

- **Xcode**：Window → Devices and Simulators → 选中设备 → `+` 选 IPA；或把 IPA 拖到设备列表。
- **Finder**（macOS Catalina+）：数据线连接，侧栏选设备，把 IPA 拖到「应用程序」区域。
- **Apple Configurator 2**：选中设备 → 添加 → App → 选 IPA。
- **免费 Apple ID 签名**：有效期 **7 天**，到期前用同一 Bundle ID 重装一次；AltStore/AltServer 可自动续签。付费账号走 TestFlight / Ad Hoc 无此限制。
- 每次安装后仍需：信任证书 + 开发者模式（见第 1 节第 5 步）。

## 6. 改动源码后怎么办

工程文件按文件路径生成稳定 UUID，新增/删除 Swift 文件或资源后**重跑生成器**即可，不会打乱 Xcode 的引用：

```bash
python3 install/generate_xcodeproj.py           # 重新生成 pbxproj + workspace + scheme
python3 install/generate_xcodeproj.py --check    # 只做语法/引用完整性校验
```

> 不要同时运行 `xcodegen generate`：`project.yml` 是等价的 XcodeGen 备份描述，两者会写同一个 `.xcodeproj`，后运行者覆盖前者。若你更习惯 XcodeGen，删掉 `.xcodeproj` 后 `cd ios && xcodegen generate` 即可切回那条路径。

## 7. 签名相关的排错

| 症状 | 原因 | 处理 |
|---|---|---|
| `Signing for "LotusPlayer" requires a development team` | 工程刻意没写 Team | 第 1 节选 Team，或命令行传 `TEAM_ID` |
| `No signing certificate "iOS Development" found` | 账号下无可用证书 | 勾选自动签名让 Xcode 生成；付费账号检查证书是否过期/被撤销 |
| `Failed to register bundle identifier` / `The app identifier cannot be registered` | Bundle ID 全球冲突 | 换唯一 ID，必要时 `configure.py <ID>` 同步三处 |
| `Provisioning profile doesn't include the ... entitlement` | 手动签名的描述文件能力不匹配 | 重新生成描述文件；本 App 仅需 `UIBackgroundModes: audio`（在 Info.plist，**不需要** entitlement） |
| 免费账号后台播放失效 | 个人 Team 的 profile 能力受限 | 付费账号可完整使用；前台播放不受影响 |
| `No such module 'AVKit'` / Swift 编译错误 | 用了过低的 Xcode、或命令行选了错误 Xcode | `sudo xcode-select -s /Applications/Xcode.app`，Xcode 15+ |
| `xcodebuild: error: Scheme LotusPlayer is not currently configured for the archive action` | scheme 丢失 | 重跑 `python3 install/generate_xcodeproj.py` |
| 装上一闪退 / 不受信任的开发者 | 未信任证书或开发者模式未开 | 第 1 节第 5 步 |
| 7 天后图标变暗 | 免费签名过期 | 同 ID 重装或 AltStore 续签 |

## 8. 与其他材料的关系

- Windows 侧载路径（无 Mac）：`install/README.md` + `install/github-actions/build-unsigned-ipa.yml`，产出**未签名** IPA 后用 Sideloadly 重签；现在云构建脚本会优先使用仓库附带的 `.xcodeproj`，不再强制安装 XcodeGen。
- App Store 上架材料：`store-listing/`、`docs/review-notes.md`、`docs/pre-submit-checklist.md`、`ci/`，与本地签名路径互不冲突。
- 装好后导入视频源：App 内 **片库 → 导入**，见 `docs/playlist-import-guide.md`；引用的 `澳门莲花卫视.m3u8` 带 `token/auth_key`，未内置，需你自己导入且会过期。
