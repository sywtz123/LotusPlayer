#!/usr/bin/env bash
# 一键在 GitHub Actions 的 macOS runner 上用真实 Xcode 打开/编译/测试本工程。
#
# 前置条件（只需一次）:
#   gh auth login --web --git-protocol https     # 浏览器授权自己的 GitHub 账号
# 然后:
#   bash install/run-cloud-verify.sh                       # 自动创建私有仓库并推送
#   bash install/run-cloud-verify.sh myname/LotusPlayer    # 或指定已有/新建仓库名
#   GITHUB_REPO=myname/LotusPlayer bash install/run-cloud-verify.sh
#
# 作用: push → gh workflow run verify-xcode-project.yml → gh run watch → 下载构建日志
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
REPO="${1:-${GITHUB_REPO:-}}"
WORKFLOW="verify-xcode-project.yml"
BRANCH="$(git branch --show-current)"

# winget 安装后 PATH 可能未刷新，做一次路径兜底
GH="$(command -v gh || true)"
if [ -z "$GH" ]; then
  for candidate in "/c/Program Files/GitHub CLI/gh.exe" "/c/Program Files (x86)/GitHub CLI/gh.exe"; do
    [ -x "$candidate" ] && GH="$candidate" && break
  done
fi
if [ -z "$GH" ]; then
  echo "❌ 未找到 gh，请执行: winget install --id GitHub.cli --exact" >&2
  exit 2
fi
if ! "$GH" auth status >/dev/null 2>&1; then
  echo "❌ 尚未登录 GitHub。请先在终端执行一次:" >&2
  echo "   \"$GH\" auth login --web --git-protocol https" >&2
  echo "   （浏览器里授权即可，不需要把密码或 token 交给本环境）" >&2
  exit 2
fi
if [ ! -d .git ]; then
  echo "❌ 当前目录不是 git 仓库" >&2
  exit 2
fi

echo "→ 同步 workflow 到 .github/workflows/"
mkdir -p .github/workflows
cp install/github-actions/verify-xcode-project.yml .github/workflows/
cp install/github-actions/build-unsigned-ipa.yml .github/workflows/
git add -A
if ! git diff --cached --quiet; then
  git commit -m "chore: sync cloud build workflows"
fi

echo "→ 推送到 GitHub"
if git remote get-url origin >/dev/null 2>&1; then
  git push -u origin "$BRANCH"
elif [ -n "$REPO" ] && "$GH" repo view "$REPO" >/dev/null 2>&1; then
  # 已有仓库：只加 remote 并推送，不重复创建
  echo "   检测到已有仓库 $REPO"
  git remote add origin "https://github.com/$REPO.git"
  if ! git push -u origin "$BRANCH"; then
    echo "❌ 推送被拒：远端可能已有初始提交（README / License）。" >&2
    echo "   建议先在 GitHub 网页建空仓库（不勾选任何初始化文件），或手动处理:" >&2
    echo "   git pull --rebase origin $BRANCH --allow-unrelated-histories && git push -u origin $BRANCH" >&2
    exit 1
  fi
elif [ -n "$REPO" ]; then
  "$GH" repo create "$REPO" --source=. --push --private --remote=origin
else
  echo "   未指定仓库名，将创建同名私有仓库（也可用参数 myname/LotusPlayer 指定）"
  "$GH" repo create LotusPlayer --source=. --push --private --remote=origin
fi

echo "→ 触发 verify-xcode-project（云端真实 Xcode）"
"$GH" workflow run "$WORKFLOW" --ref "$BRANCH"

echo "→ 等待 workflow 启动"
RUN_ID=""
for _ in 1 2 3 4 5 6 7 8 9 10; do
  RUN_ID="$("$GH" run list --workflow="$WORKFLOW" --branch="$BRANCH" --limit 1 \
    --json databaseId -q '.[0].databaseId' 2>/dev/null || true)"
  [ -n "$RUN_ID" ] && [ "$RUN_ID" != "null" ] && break
  sleep 2
done
if [ -z "$RUN_ID" ] || [ "$RUN_ID" = "null" ]; then
  echo "❌ 未查到运行记录，请在 GitHub 网页 Actions 页确认 workflow 是否存在" >&2
  exit 1
fi

echo "→ Run #$RUN_ID（约 5–10 分钟）"
"$GH" run watch "$RUN_ID" --exit-status || true
echo "→ 运行详情"
"$GH" run view "$RUN_ID" --json status,conclusion,url,displayTitle,updatedAt
echo "→ 下载构建日志"
mkdir -p build/cloud-logs
"$GH" run download "$RUN_ID" --name xcode-verify-logs --dir build/cloud-logs || \
  echo "   （本次无日志 artifact，可用 gh run view $RUN_ID --log-failed 查看）"
echo "✅ 完成。日志目录: build/cloud-logs"
