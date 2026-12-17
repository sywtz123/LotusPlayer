#!/usr/bin/env bash
# 在 macOS 上一键校验并用 Xcode 打开 LotusPlayer 工程。
# 用法:
#   bash install/open-on-mac.sh            # 检查 + 打开 Xcode
#   bash install/open-on-mac.sh --build    # 额外做一次模拟器构建（无需签名）
#   bash install/open-on-mac.sh --test     # 额外跑模拟器构建 + 单元测试（无需签名）
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PROJECT="$ROOT/ios/LotusPlayer.xcodeproj"
MODE="${1:-}"

if [ "$(uname -s)" != "Darwin" ]; then
  echo "❌ 此脚本只能在 macOS 上运行（Xcode 仅支持 macOS）。" >&2
  echo "   Windows 上请改看 install/NO-XCODE-ON-WINDOWS.md" >&2
  exit 2
fi
if [ ! -d "/Applications/Xcode.app" ]; then
  echo "❌ 未找到 Xcode：请从 Mac App Store 安装 Xcode 15+，或 developer.apple.com 下载 .xip。" >&2
  exit 2
fi
if ! command -v xcodebuild >/dev/null 2>&1; then
  echo "❌ xcodebuild 不可用，执行: sudo xcode-select -s /Applications/Xcode.app" >&2
  exit 2
fi
if [ ! -d "$PROJECT" ]; then
  echo "❌ 缺少 $PROJECT，请确认解压了完整的 LotusPlayer 目录。" >&2
  exit 2
fi

echo "→ Xcode 版本"
xcodebuild -version || {
  echo "❌ Xcode 许可未接受，执行: sudo xcodebuild -license accept" >&2
  exit 2
}
echo "→ 工程结构校验（不写入）"
python3 "$ROOT/install/generate_xcodeproj.py" --check
echo "→ Xcode 识别到的 target / scheme（等价于打开工程）"
xcodebuild -list -project "$PROJECT"

if [ "$MODE" = "--build" ] || [ "$MODE" = "--test" ]; then
  echo "→ 模拟器构建（跳过签名）"
  xcodebuild -project "$PROJECT" -scheme LotusPlayer -configuration Debug \
    -destination 'generic/platform=iOS Simulator' \
    -derivedDataPath "$ROOT/build/DerivedData" \
    CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO \
    clean build
fi
if [ "$MODE" = "--test" ]; then
  echo "→ 单元测试（模拟器）"
  xcodebuild -project "$PROJECT" -scheme LotusPlayer -configuration Debug \
    -destination "platform=iOS Simulator,name=${SIMULATOR:-iPhone 15}" \
    -derivedDataPath "$ROOT/build/DerivedData" \
    CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO \
    test
fi

echo "→ 用 Xcode 打开工程"
open "$PROJECT"
echo "✅ 已打开。下一步: Target LotusPlayer → Signing & Capabilities → 选你自己的 Team、改 Bundle ID → 连 iPhone 点 Run"
echo "   详见 install/MAC-BUILD.md"
