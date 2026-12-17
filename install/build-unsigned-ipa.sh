#!/usr/bin/env bash
# 在 macOS（或 GitHub Actions macOS runner）上生成【未签名 IPA】。
# 免费 Apple ID 不能在 CI 上自动签名，因此这里产出未签名包，
# 再由 Windows 上的 Sideloadly / AltStore 用你自己的 Apple ID 重签后侧载。
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD="$ROOT/build"

cd "$ROOT/ios"
if [ ! -d LotusPlayer.xcodeproj ]; then
  # 仓库已附带可直接打开的 .xcodeproj；仅在工程缺失时才需要 XcodeGen
  if ! command -v xcodegen >/dev/null 2>&1; then
    echo "→ 安装 XcodeGen"
    brew install xcodegen
  fi
  echo "→ 生成 Xcode 工程"
  xcodegen generate
else
  echo "→ 使用仓库附带的 LotusPlayer.xcodeproj（无需 XcodeGen）"
fi

echo "→ 清理旧产物"
rm -rf "$BUILD"
mkdir -p "$BUILD"

echo "→ xcodebuild archive（不签名）"
xcodebuild \
  -project LotusPlayer.xcodeproj \
  -scheme LotusPlayer \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath "$BUILD/LotusPlayer.xcarchive" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  clean archive

APP="$BUILD/LotusPlayer.xcarchive/Products/Applications/LotusPlayer.app"
if [ ! -d "$APP" ]; then
  echo "❌ 未找到 $APP，构建失败" >&2
  exit 1
fi

echo "→ 打包为 IPA"
mkdir -p "$BUILD/Payload"
cp -R "$APP" "$BUILD/Payload/"
(cd "$BUILD" && zip -qry LotusPlayer-unsigned.ipa Payload)

echo "✅ 完成: $BUILD/LotusPlayer-unsigned.ipa"
echo "   这是【未签名】包，不能直接安装；请用 Sideloadly / AltStore 重签后侧载。"
