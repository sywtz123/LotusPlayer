# 移动 CI/CD 配置

平台: ios ｜ 服务: github ｜ Scheme: `LotusPlayer`

## 需要配置的密钥（Secrets / Variables）
- `IOS_SCHEME=LotusPlayer`（与 `ios/LotusPlayer.xcodeproj` 的 shared scheme 名一致）
- `MATCH_PASSWORD`：Fastlane Match 证书仓库密码
- `FASTLANE_APPLE_ID` / `FASTLANE_PASSWORD`：建议改为 App Store Connect API Key（`.p8` + Key ID + Issuer ID）放入 Secrets
- `DEVELOPMENT_TEAM` 由 Xcode Signing 或 Match 管理，**不要写入仓库**

> 本任务只交付 iOS 工程；CI 配置中不含 Android 签名密钥需求。
> `.xcodeproj` 已随仓库交付：`ci.yml` 只做 `xcodebuild -list` 校验，`Fastfile` 用绝对路径指向 `ios/LotusPlayer.xcodeproj`，无需在 CI 上安装 XcodeGen 或生成工程。
> 把 `ios/`、`ci/` 合并到真实仓库根目录后，`Fastfile` 中的相对定位与 `ci.yml` 的 `working-directory: ci` 需相应调整。

## 本地验证
```bash
# 工程可直接打开，无需生成
open ios/LotusPlayer.xcodeproj
xcodebuild -project ios/LotusPlayer.xcodeproj -scheme LotusPlayer \
  -destination 'platform=iOS Simulator,name=iPhone 15' test

# Fastlane（在 ci/ 目录下执行）
cd ci && bundle install
bundle exec fastlane ios_test
```

## 上架
- `bundle exec fastlane ios_beta`  → 内部/TestFlight
- `bundle exec fastlane ios_release` → 商店全量（需先在商店后台建好应用与版本）

只想在本机自行签名并装到 iPhone 时不需要本目录，见 `../install/MAC-BUILD.md`。
