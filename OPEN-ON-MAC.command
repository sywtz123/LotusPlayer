#!/bin/bash
# macOS 双击本文件：校验并用 Xcode 打开 LotusPlayer 工程。
cd "$(dirname "$0")" || exit 1
bash install/open-on-mac.sh
echo ""
echo "（窗口可直接关闭；完整签名与安装说明见 install/MAC-BUILD.md）"
read -r -n 1 -s -p "按任意键关闭窗口..." || true
echo ""
