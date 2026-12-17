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

# ---------------------------------------------------------------------------
# 可选：生成「第三方签名工具兼容包」（爱思助手 / 爱思 IPA 签名等）。
# 部分 Windows 重签工具要求 .app 已带 CodeSignature 结构，且对 Info.plist 中的
# 非 ASCII 显示名解析不佳（爱思助手错误码 44/45）。这里做 ad-hoc 预签 +
# ASCII 显示名，证书/描述文件仍为空，必须经工具用你自己的 Apple ID 重签。
# 关闭方式：TOOL_COMPAT_IPA=0 bash install/build-unsigned-ipa.sh
# ---------------------------------------------------------------------------
if [ "${TOOL_COMPAT_IPA:-1}" = "1" ]; then
  echo "→ 生成工具兼容包（ad-hoc 预签 + ASCII 显示名）"
  TOOLDIR="$BUILD/tool-ipa"
  rm -rf "$TOOLDIR"
  mkdir -p "$TOOLDIR/Payload"
  cp -R "$APP" "$TOOLDIR/Payload/"
  TOOLAPP="$TOOLDIR/Payload/LotusPlayer.app"
  plutil -replace CFBundleDisplayName -string "LotusPlayer" "$TOOLAPP/Info.plist"
  plutil -replace CFBundleName -string "LotusPlayer" "$TOOLAPP/Info.plist"
  plutil -replace CFBundleVersion -string "1.0.0" "$TOOLAPP/Info.plist"
  codesign --force --sign - --timestamp=none "$TOOLAPP"
  codesign -dv "$TOOLAPP" 2>&1 | head -8 || true
  # -D: 不写入 0 字节目录条目，部分 Windows 重签工具解包时会因此报错（爱思错误码 44）
  (cd "$TOOLDIR" && zip -qry -D "$BUILD/LotusPlayer-tool.ipa" Payload)
  echo "✅ 完成: $BUILD/LotusPlayer-tool.ipa（供爱思助手等重签工具使用）"
fi
