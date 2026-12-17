# 为什么这台 Windows 装不了 Xcode，以及怎么「直接开这台工程」

## 结论（已实测）

| 检查项 | 结果 |
|---|---|
| 操作系统 | Windows 11 Home China，Build 26300，x64，Intel i5-11400H |
| `xcodebuild` / Xcode / Homebrew | 均不存在 |
| `winget search --id Apple.Xcode` | **找不到与输入条件匹配的程序包**（搜 "Xcode" 只返回同名无关的代码编辑器） |
| 虚拟机软件 / 远程 Mac SSH 配置 | 均未发现 |

**Xcode 只有 macOS 版，Apple 不提供 Windows 版**；同时 macOS 的软件许可只允许在 Apple 品牌硬件上运行，所以在非 Apple 电脑上用虚拟机或 Hackintosh 装 macOS + Xcode 属于违反许可的做法，我不会代做或提供教程。因此这台机器上**装不了 Xcode，也无法在这里编译/签名 iOS 应用**。

Xcode 本身**免费**：在有 Apple 硬件的 Mac 上从 **Mac App Store 搜索 Xcode** 安装（或 developer.apple.com 下载 .xip），约 20–40 GB 磁盘空间，Xcode 15+ 即可打开本工程。

---

## 路径 A：把工程拷到 Mac（最接近「直接打开」）

已生成便携包 **`LotusPlayer-for-Mac.zip`**（与本目录同级，内含完整工程，脚本已带可执行权限）。用 U 盘 / 网盘 / 微信文件传输拷到 Mac：

1. 双击 zip 解压得到 `LotusPlayer/` 目录。
2. 在 Mac 上装好 Xcode 15+（Mac App Store，免费）。
3. 双击目录里的 **`OPEN-ON-MAC.command`**（首次可能需在「系统设置 → 隐私与安全性」允许打开；若被拦截，终端执行 `chmod +x OPEN-ON-MAC.command`）。它会自动：检查 Xcode → 校验 `project.pbxproj` → `xcodebuild -list` 列出 target/scheme → `open` 用 Xcode 打开工程。
   - 也可直接双击 `ios/LotusPlayer.xcodeproj`，或命令行 `bash install/open-on-mac.sh`（加 `--build` / `--test` 可顺带在模拟器构建与跑单测，均**不需要签名**）。
4. Xcode 里 **Signing & Capabilities** 选你自己的 Team、改 Bundle ID → 连 iPhone 点 Run。签名细节见 [`MAC-BUILD.md`](MAC-BUILD.md)。

## 路径 B：没有 Mac，现在就想让「真 Xcode」打开这份工程

### 已替你做完的准备（本机已就绪）

- 已安装 **GitHub CLI 2.108.0**（`winget`，位于 `C:\Program Files\GitHub CLI\gh.exe`）
- 已在 `LotusPlayer/` 初始化 git 仓库并提交全部 **80 个文件**（含 `.gitattributes` 保证 LF 换行，避免 Mac 上脚本失效）
- `.github/workflows/` 下已放好 `verify-xcode-project.yml` 与 `build-unsigned-ipa.yml` 两个 workflow
- 已提供一键脚本 `install/run-cloud-verify.sh`：同步 workflow → 创建/连接私有仓库并 push → `gh workflow run` → `gh run watch` → 下载 `xcode-verify-logs` 日志到 `build/cloud-logs/`

### 只差一步：你的 GitHub 账号授权

本机没有任何 GitHub 凭据，创建仓库与触发 workflow 必须经你的账号授权。在终端（Git Bash）执行一次：

```bash
"/c/Program Files/GitHub CLI/gh.exe" auth login --web --git-protocol https
```

按提示在浏览器完成授权（**不需要把密码或 token 交给本环境**）。然后运行：

```bash
bash install/run-cloud-verify.sh                        # 自动创建同名私有仓库
bash install/run-cloud-verify.sh <你的用户名>/LotusPlayer  # 或指定仓库名
```

用 GitHub Actions 的 macOS 云端 runner（Apple 硬件、预装 Xcode），无需任何签名配置：

它会依次执行：`xcodebuild -version` → `xcodebuild -list -project ios/LotusPlayer.xcodeproj`（相当于 Xcode 打开工程后看到的 target/scheme）→ pbxproj 校验 → 模拟器 `clean build` → 单元测试，并把 `xcodebuild-*.log` 上传为 artifact。`run_build` 可关掉编译、`simulator` 可指定模拟器名称。公开仓库的 `macos-14` runner 免费，一次约 5–10 分钟。

> 这是命令行 Xcode，不是图形界面。若想要可远程桌面的 Mac，可选商业云 Mac 服务（MacinCloud、AWS EC2 Mac Dedicated Host 等，由服务商提供 Apple 硬件，按小时/月付费），把 zip 传上去后按路径 A 操作。

## 路径 C：没有 Mac，只想装到 iPhone

已有完整链路，见 [`README.md`](README.md)：

```bash
python3 install/configure.py com.<你的拼音>.lotusplayer
mkdir -p .github/workflows && cp install/github-actions/build-unsigned-ipa.yml .github/workflows/
# 推到 GitHub → Actions 云构建未签名 IPA → Sideloadly 用自己的 Apple ID 重签侧载
```

免费 Apple ID 签名 7 天有效；同样不需要在这台 Windows 上装 Xcode。

## 这台 Windows 上还能做什么

- **看/改代码**：用 VS Code 打开 `LotusPlayer/`，装 Swift 语法高亮扩展即可浏览 21 个 Swift 文件、pbxproj、plist 与文档；改完再按路径 A/B 到 Mac/云端编译。
- **改 Bundle ID / 校验工程**：`python3 install/configure.py <ID>`、`python3 install/generate_xcodeproj.py --check` 都是纯 Python，Windows 可直接跑。
- **不能做**：编译 SwiftUI/AVFoundation 代码、Archive、签名、生成可安装 IPA、真机调试。别用名字带 "Xcode" 的 Windows 编辑器冒充，它们无法打开 `.xcodeproj`。

---

## 本环境无法代做的

- 在这台 Windows 上安装 Xcode 或 macOS，或提供非 Apple 硬件上的 macOS 虚拟机方案。
- 代你在 Mac 上点安装 Xcode、登录 Apple 账号、选签名 Team、连 iPhone 点信任。
- 生成任何已签名的、可双击安装到 iPhone 的软件包。
