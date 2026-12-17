#!/usr/bin/env python3
"""把本地工程通过已授权的 GitHub MCP 连接器推到远端，并触发云端 Xcode 验证。

无需 gh CLI 登录、无需 PAT：凭据由运行环境注入，本脚本不落地任何密钥。
文本外的二进制（占位图标 PNG）由 CI 用 install/generate_app_icon.py 生成。

用法：
    python3 install/push_via_mcp.py [--repo LotusPlayer] [--public]
"""
import argparse
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from mcp_github_client import call  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parents[1]
SKIP_DIRS = {".git", "__pycache__", "build", "DerivedData", "xcuserdata", ".idea", ".vscode"}
SKIP_SUFFIX = {".png", ".jpg", ".jpeg", ".zip", ".pyc", ".ipa", ".xcarchive", ".p12", ".mobileprovision"}
TRIGGER_FILE = ".github/workflows/verify-on-push.yml"
MAX_BATCH_BYTES = 180_000
MAX_BATCH_FILES = 30


def collect():
    files = []
    for p in sorted(ROOT.rglob("*")):
        if not p.is_file():
            continue
        rel = p.relative_to(ROOT)
        if any(part in SKIP_DIRS for part in rel.parts):
            continue
        if p.suffix.lower() in SKIP_SUFFIX or p.name in {".DS_Store", "Thumbs.db"}:
            continue
        if rel.as_posix() == TRIGGER_FILE:
            continue
        try:
            content = p.read_text(encoding="utf-8")
        except UnicodeDecodeError:
            print("  跳过非文本:", rel)
            continue
        files.append({"path": rel.as_posix(), "content": content})
    return files


def text(result):
    parts = []
    for c in result.get("content", []) if isinstance(result, dict) else []:
        if isinstance(c, dict) and c.get("type") == "text":
            parts.append(c.get("text", ""))
    return " ".join(parts)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", default="LotusPlayer")
    ap.add_argument("--public", action="store_true")
    ap.add_argument("--existing", action="store_true", help="仓库已存在，跳过创建（连接器无建仓权限时使用）")
    args = ap.parse_args()

    me = call("get_me", {})
    t = text(me)
    # get_me 返回的是用户资料文本/JSON
    import json
    try:
        owner = json.loads(t)["login"]
    except Exception:
        import re
        m = re.search(r'"login"\s*:\s*"([^"]+)"', t)
        owner = m.group(1) if m else None
    if not owner:
        print("无法获取 GitHub 用户名:", t[:300], file=sys.stderr)
        return 2
    print("GitHub 账号:", owner)

    if args.existing:
        print("→ 跳过创建仓库，使用已有仓库", f"{owner}/{args.repo}")
    else:
        print("→ 创建/确认仓库", f"{owner}/{args.repo}")
        created = text(call("create_repository", {
            "name": args.repo,
            "description": "莲影播放器 - SwiftUI/AVPlayer iOS 播放器工程与云端 Xcode 验证",
            "private": not args.public,
            "autoInit": True,
        }))
        print("  ", created[:400].replace("\n", " "))
        if "failed to" in created.lower() and "already exists" not in created.lower():
            print("❌ 连接器无权创建仓库（通常是 GitHub App 权限不足）。", file=sys.stderr)
            print("   请在 GitHub 网页手动建空仓库后重试，或使用 --existing。", file=sys.stderr)
            return 3

    files = collect()
    trigger = {"path": TRIGGER_FILE, "content": (ROOT / TRIGGER_FILE).read_text(encoding="utf-8")}
    print("待推送文本文件:", len(files) + 1,
          "| 总字节:", sum(len(f["content"].encode("utf-8")) for f in files + [trigger]))

    # 先把非触发文件分批推送（此时仓库还没有 push 触发型 workflow）
    batch, size, n = [], 0, 0
    def flush(batch, n):
        if not batch:
            return n
        r = call("push_files", {
            "owner": owner, "repo": args.repo, "branch": "main",
            "files": batch,
            "message": "chore: sync LotusPlayer project for cloud Xcode verification",
        })
        out = text(r)
        print(f"  批次 {n}: {len(batch)} 文件 -> {out[:180].replace(chr(10), ' ')}")
        if "failed to" in out.lower():
            raise RuntimeError(f"批次 {n} 推送失败，中止后续推送")
        return n

    for f in files:
        b = len(f["content"].encode("utf-8"))
        if batch and (size + b > MAX_BATCH_BYTES or len(batch) >= MAX_BATCH_FILES):
            n += 1
            flush(batch, n)
            batch, size = [], 0
        batch.append(f)
        size += b
    if batch:
        n += 1
        flush(batch, n)

    # 最后推送触发文件，使 push 事件真正启动一次云端 Xcode 编译
    r = call("push_files", {
        "owner": owner, "repo": args.repo, "branch": "main",
        "files": [trigger],
        "message": "ci: add push-triggered real Xcode verification",
    })
    out = text(r)
    print("  触发批次:", out[:220].replace("\n", " "))
    if "failed to" in out.lower():
        return 3
    print()
    print("✅ 已推送到", f"https://github.com/{owner}/{args.repo}")
    print("   云端 Xcode 验证应由最后一次 push 自动启动；报告将写回 build/cloud-verify-report.md")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
