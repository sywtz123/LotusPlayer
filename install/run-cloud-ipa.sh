#!/usr/bin/env bash
# 一键重跑云端未签名 IPA 构建（GitHub Actions 真实 Xcode），并把产物下载到 build/。
#
# 用法:
#   bash install/run-cloud-ipa.sh                              # 使用默认 com.sywtz123.lotusplayer
#   bash install/run-cloud-ipa.sh com.zhangsan.lotusplayer    # 换成自己的唯一 Bundle ID
#
# 前置: gh auth login --web --git-protocol https（需含 workflow scope）
# 产物: build/LotusPlayer-unsigned.ipa（未签名，需 Sideloadly / AltStore 重签）
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
GH="$(command -v gh || true)"
if [ -z "$GH" ]; then
  for candidate in "/c/Program Files/GitHub CLI/gh.exe" "/c/Program Files (x86)/GitHub CLI/gh.exe"; do
    [ -x "$candidate" ] && GH="$candidate" && break
  done
fi
[ -n "$GH" ] || { echo "❌ 未找到 gh" >&2; exit 2; }

NWO="${GITHUB_REPO:-sywtz123/LotusPlayer}"
BID="${1:-com.sywtz123.lotusplayer}"
REF="main"
export HTTPS_PROXY="${HTTPS_PROXY:-http://127.0.0.1:2334}"
export HTTP_PROXY="${HTTP_PROXY:-http://127.0.0.1:2334}"

echo "=== 0. 授权状态 ==="
"$GH" auth status 2>&1 | grep -i "Token scopes" || true

echo "=== 1. 记录当前最新运行 ==="
BEFORE="$("$GH" run list --repo "$NWO" --workflow=build-unsigned-ipa.yml --limit 1 \
  --json databaseId --jq '.[0].databaseId // 0' 2>/dev/null || echo 0)"
echo "   last run: $BEFORE"

echo "=== 2. 触发 build-unsigned-ipa (bundle_id=$BID) ==="
"$GH" workflow run build-unsigned-ipa.yml --repo "$NWO" --ref "$REF" -f "bundle_id=$BID"

echo "=== 3. 等待新运行出现 ==="
RUN_ID=""
for _ in $(seq 1 30); do
  ID="$("$GH" run list --repo "$NWO" --workflow=build-unsigned-ipa.yml --limit 1 \
    --json databaseId --jq '.[0].databaseId // empty' 2>/dev/null || true)"
  if [ -n "$ID" ] && [ "$ID" != "$BEFORE" ] && [ "$ID" != "0" ]; then RUN_ID="$ID"; break; fi
  sleep 4
done
[ -n "$RUN_ID" ] || { echo "❌ 未检测到新运行，请到 https://github.com/$NWO/actions 查看" >&2; exit 1; }
echo "   https://github.com/$NWO/actions/runs/$RUN_ID"

echo "=== 4. 等待构建完成 ==="
"$GH" run watch "$RUN_ID" --repo "$NWO" --interval 15 --exit-status || true
"$GH" run view "$RUN_ID" --repo "$NWO" --json status,conclusion,url

echo "=== 5. 下载 IPA ==="
mkdir -p build
# gh run download 解压时遇到同名文件会报 "file exists"，先清掉旧产物
rm -f build/LotusPlayer-unsigned.ipa build/LotusPlayer-tool.ipa
"$GH" run download "$RUN_ID" --repo "$NWO" --name LotusPlayer-unsigned-ipa --dir build/ || {
  echo "❌ artifact 下载失败，失败步骤日志："
  "$GH" run view "$RUN_ID" --repo "$NWO" --log-failed 2>&1 | tail -80 || true
  exit 1
}
echo "✅ 完成: build/LotusPlayer-unsigned.ipa"
ls -lh build/LotusPlayer-unsigned.ipa
echo "   下一步：Sideloadly / AltStore 用你自己的 Apple ID 重签后侧载（Bundle ID 保持 $BID）"
