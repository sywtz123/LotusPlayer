#!/usr/bin/env python3
"""通过 gh api（api.github.com）把工程推送到 GitHub，绕开本机 github.com 不可达的限制。

用途：当 git push / 设备授权因 github.com:443 不通而失败，但 api.github.com 可达时，
用 REST 内容 API 初始化 main 分支，再用 GraphQL createCommitOnBranch 批量提交全部文本文件。

用法：
    python3 install/push_via_api.py --owner sywtz123 --repo LotusPlayer
"""
import argparse
import base64
import json
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
GH = r"C:\Program Files\GitHub CLI\gh.exe"
SKIP_DIRS = {".git", "__pycache__", "build", "DerivedData", "xcuserdata", ".idea", ".vscode"}
SKIP_SUFFIX = {".png", ".jpg", ".jpeg", ".zip", ".pyc", ".ipa", ".xcarchive", ".p12", ".mobileprovision"}
TRIGGER = ".github/workflows/verify-on-push.yml"
MUTATION = """mutation($input: CreateCommitOnBranchInput!) {
  createCommitOnBranch(input: $input) { commit { oid url } }
}"""


def gh_api(args, payload=None, timeout=180):
    cmd = [GH, "api"] + args
    if payload is not None:
        cmd += ["--input", "-"]
    r = subprocess.run(cmd, input=json.dumps(payload) if payload is not None else None,
                       text=True, capture_output=True, timeout=timeout)
    if r.returncode != 0:
        raise RuntimeError(f"gh api 失败: {r.stderr.strip()[:500]} | {r.stdout.strip()[:500]}")
    return json.loads(r.stdout) if r.stdout.strip() else {}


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
        try:
            content = p.read_text(encoding="utf-8")
        except UnicodeDecodeError:
            continue
        files.append({"path": rel.as_posix(), "contents": base64.b64encode(content.encode("utf-8")).decode()})
    return files


def head_oid(nwo, branch="main"):
    d = gh_api([f"repos/{nwo}/git/ref/heads/{branch}"])
    return d["object"]["sha"]


def commit(nwo, additions, head, message):
    return gh_api(["graphql"], {
        "query": MUTATION,
        "variables": {"input": {
            "branch": {"repositoryNameWithOwner": nwo, "branchName": "main"},
            "message": {"headline": message},
            "fileChanges": {"additions": additions},
            "expectedHeadOid": head,
        }},
    })


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--owner", default="sywtz123")
    ap.add_argument("--repo", default="LotusPlayer")
    args = ap.parse_args()
    nwo = f"{args.owner}/{args.repo}"

    files = collect()
    workflows = [f for f in files if f["path"].startswith(".github/workflows/")]
    normal = [f for f in files if not f["path"].startswith(".github/workflows/")
              and f["path"] != TRIGGER]
    # verify-on-push.yml 单独最后提交，使 push 事件恰好触发一次云端编译
    trigger = [f for f in workflows if f["path"] == TRIGGER]
    other_workflows = [f for f in workflows if f["path"] != TRIGGER]

    print(f"目标仓库: {nwo} | 文本文件: {len(files)} | workflow: {len(workflows)}")
    head = head_oid(nwo)
    print("当前 main HEAD:", head[:12])

    def batch_push(items, message, max_bytes=220_000, max_items=35):
        nonlocal head
        batch, size = [], 0
        idx = 0
        for f in items:
            b = len(f["contents"])
            if batch and (size + b > max_bytes or len(batch) >= max_items):
                idx += 1
                r = commit(nwo, batch, head, f"{message} (part {idx})")
                c = r.get("data", {}).get("createCommitOnBranch", {})
                if not c or not c.get("commit"):
                    raise RuntimeError(f"提交失败: {json.dumps(r, ensure_ascii=False)[:600]}")
                head = c["commit"]["oid"]
                print(f"  part {idx}: {len(batch)} 文件 -> {head[:12]}")
                batch, size = [], 0
            batch.append(f)
            size += b
        if batch:
            idx += 1
            r = commit(nwo, batch, head, f"{message} (part {idx})" if idx > 1 else message)
            c = r.get("data", {}).get("createCommitOnBranch", {})
            if not c or not c.get("commit"):
                raise RuntimeError(f"提交失败: {json.dumps(r, ensure_ascii=False)[:600]}")
            head = c["commit"]["oid"]
            print(f"  part {idx}: {len(batch)} 文件 -> {head[:12]}")

    print("→ 推送工程文件（不含 workflow）")
    batch_push(normal, "feat: LotusPlayer iOS project sources, assets and tooling")
    print("→ 推送手动触发型 workflow")
    batch_push(other_workflows, "ci: add dispatch-only cloud build workflows")
    print("→ 推送 push 触发型 workflow（触发云端 Xcode 验证）")
    batch_push(trigger, "ci: add push-triggered real Xcode verification")
    print()
    print("✅ 全部推送完成，最终 HEAD:", head)
    print("   仓库: https://github.com/" + nwo)
    print("   Actions: https://github.com/" + nwo + "/actions")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except Exception as e:
        print("❌", e, file=sys.stderr)
        raise SystemExit(1)
