#!/usr/bin/env bash
# 在 macOS 上用【你自己的签名配置】构建并导出已签名 IPA。
# 工程本身不含任何账号/证书/Team 信息，全部通过环境变量或 Xcode UI 提供。
#
# 最简用法（Xcode 自动签名，需付费或免费开发者账号的 Team ID）:
#   TEAM_ID=ABCDE12345 bash install/build-signed.sh development
#
# 手动签名:
#   SIGNING_MODE=manual TEAM_ID=ABCDE12345 \
#     CODE_SIGN_IDENTITY="iPhone Distribution" \
#     PROVISIONING_PROFILE_SPECIFIER="My Ad Hoc Profile" \
#     bash install/build-signed.sh ad-hoc
#
# 参数 1（导出方式）: development | ad-hoc | app-store | enterprise，默认 development
# 可选环境变量:
#   BUNDLE_ID            覆盖 Bundle ID（默认读取 pbxproj 当前值）
#   CONFIGURATION        Debug / Release，默认 Release
#   TEAM_ID              自动签名时的 DEVELOPMENT_TEAM（10 位，如 ABCDE12345）
#   SIGNING_MODE         automatic（默认）| manual
#   CODE_SIGN_IDENTITY   手动签名的证书名，默认 "Apple Development"
#   PROVISIONING_PROFILE_SPECIFIER  手动签名的描述文件名
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PROJECT="$ROOT/ios/LotusPlayer.xcodeproj"
BUILD="$ROOT/build"

METHOD="${1:-development}"
case "$METHOD" in
  development|ad-hoc|app-store|enterprise) ;;
  *) echo "❌ 未知的导出方式: $METHOD（应为 development / ad-hoc / app-store / enterprise）" >&2; exit 2 ;;
esac

if [ "$(uname -s)" != "Darwin" ]; then
  echo "❌ 此脚本只能在 macOS + Xcode 上运行。Windows 侧载请改看 install/README.md" >&2
  exit 2
fi
if ! command -v xcodebuild >/dev/null 2>&1; then
  echo "❌ 未找到 xcodebuild：请先安装 Xcode 并执行 sudo xcode-select -s /Applications/Xcode.app" >&2
  exit 2
fi
if [ ! -d "$PROJECT" ]; then
  echo "❌ 缺少 $PROJECT，请先运行: python3 install/generate_xcodeproj.py" >&2
  exit 2
fi

# 默认沿用工程里已配置的 Bundle ID（configure.py 改过就跟着变）
CURRENT_ID="$(grep -m1 'PRODUCT_BUNDLE_IDENTIFIER = ' "$PROJECT/project.pbxproj" \
  | sed -E 's/.*PRODUCT_BUNDLE_IDENTIFIER = ([^;]+);.*/\1/' | tr -d '"')"
BUNDLE_ID="${BUNDLE_ID:-$CURRENT_ID}"
CONFIGURATION="${CONFIGURATION:-Release}"
SIGNING_MODE="${SIGNING_MODE:-automatic}"
CODE_SIGN_IDENTITY="${CODE_SIGN_IDENTITY:-Apple Development}"

SIGN_ARGS=()
if [ "$SIGNING_MODE" = "automatic" ]; then
  if [ -z "${TEAM_ID:-}" ]; then
    echo "❌ 自动签名需要 TEAM_ID（Apple Developer 账号的 10 位 Team ID）。" >&2
    echo "   在 Xcode → Settings → Accounts 可看到；或改用 SIGNING_MODE=manual。" >&2
    echo "   也可以完全跳过本脚本，直接用 Xcode 打开工程在 Signing & Capabilities 选 Team 后 Run。" >&2
    exit 2
  fi
  SIGN_ARGS+=(CODE_SIGN_STYLE=Automatic "DEVELOPMENT_TEAM=$TEAM_ID" -allowProvisioningUpdates)
  EXPORT_STYLE="automatic"
elif [ "$SIGNING_MODE" = "manual" ]; then
  SIGN_ARGS+=(CODE_SIGN_STYLE=Manual "CODE_SIGN_IDENTITY=$CODE_SIGN_IDENTITY")
  if [ -n "${PROVISIONING_PROFILE_SPECIFIER:-}" ]; then
    SIGN_ARGS+=("PROVISIONING_PROFILE_SPECIFIER=$PROVISIONING_PROFILE_SPECIFIER")
  fi
  EXPORT_STYLE="manual"
else
  echo "❌ SIGNING_MODE 只能是 automatic 或 manual" >&2
  exit 2
fi

echo "→ 工程:      $PROJECT"
echo "→ Bundle ID: $BUNDLE_ID"
echo "→ 签名:      $SIGNING_MODE${TEAM_ID:+ / Team $TEAM_ID}"
echo "→ 导出:      $METHOD ($CONFIGURATION)"

rm -rf "$BUILD/LotusPlayer.xcarchive" "$BUILD/export" "$BUILD/ExportOptions.plist"
mkdir -p "$BUILD"

echo "→ xcodebuild archive"
xcodebuild \
  -project "$PROJECT" \
  -scheme LotusPlayer \
  -configuration "$CONFIGURATION" \
  -destination 'generic/platform=iOS' \
  -archivePath "$BUILD/LotusPlayer.xcarchive" \
  "PRODUCT_BUNDLE_IDENTIFIER=$BUNDLE_ID" \
  "${SIGN_ARGS[@]}" \
  clean archive

echo "→ 生成 ExportOptions.plist"
{
  cat <<'PLIST_HEAD'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
PLIST_HEAD
  printf '\t<key>method</key><string>%s</string>\n' "$METHOD"
  printf '\t<key>signingStyle</key><string>%s</string>\n' "$EXPORT_STYLE"
  [ -n "${TEAM_ID:-}" ] && printf '\t<key>teamID</key><string>%s</string>\n' "$TEAM_ID"
  if [ "$EXPORT_STYLE" = "manual" ] && [ -n "${PROVISIONING_PROFILE_SPECIFIER:-}" ]; then
    printf '\t<key>provisioningProfiles</key>\n\t<dict>\n'
    printf '\t\t<key>%s</key><string>%s</string>\n' "$BUNDLE_ID" "$PROVISIONING_PROFILE_SPECIFIER"
    printf '\t</dict>\n'
  fi
  cat <<'PLIST_TAIL'
	<key>stripSwiftSymbols</key><true/>
	<key>thinning</key><string>&lt;none&gt;</string>
</dict>
</plist>
PLIST_TAIL
} > "$BUILD/ExportOptions.plist"

echo "→ xcodebuild -exportArchive"
xcodebuild -exportArchive \
  -archivePath "$BUILD/LotusPlayer.xcarchive" \
  -exportOptionsPlist "$BUILD/ExportOptions.plist" \
  -exportPath "$BUILD/export" \
  -allowProvisioningUpdates

IPA="$(find "$BUILD/export" -maxdepth 1 -name '*.ipa' -print -quit)"
if [ -z "$IPA" ]; then
  echo "❌ 导出完成但未找到 IPA，请查看上方 xcodebuild 日志" >&2
  exit 1
fi
echo "✅ 已签名 IPA: $IPA"
echo "   安装方式: Xcode → Window → Devices and Simulators → 选中设备 → '+' 添加该 IPA；"
echo "   或用 Apple Configurator / Finder 拖入。app-store 方式则用于上传 App Store Connect。"
