#!/usr/bin/env python3
"""通过 WorkBuddy 已授权的 GitHub MCP 代理操作远端仓库。

凭据只从运行环境的 CODEBUDDY_MCP_CONFIG 读取，不写入仓库、不打印。
用途：在没有 gh CLI 登录的情况下，把本地工程推到 GitHub 并触发云端 Actions。

用法：
    python3 install/mcp_github_client.py list-tools
    python3 install/mcp_github_client.py call <tool_name> <json-arguments-file>
"""
import json
import os
import sys
import urllib.request
import urllib.error

CONFIG_ENV = "CODEBUDDY_MCP_CONFIG"


def config():
    raw = os.environ.get(CONFIG_ENV)
    if not raw:
        raise SystemExit(f"缺少环境变量 {CONFIG_ENV}（GitHub 连接器未启用）")
    d = json.loads(raw)
    try:
        return d["mcpServers"]["github"]
    except KeyError:
        raise SystemExit("MCP 配置中没有 github 连接器")


def rpc(method, params=None, session=None, notify=False):
    cfg = config()
    headers = {
        "Content-Type": "application/json",
        "Accept": "application/json, text/event-stream",
        "User-Agent": "lotusplayer-cloud-verify/1.0",
        **cfg.get("headers", {}),
    }
    if session:
        headers["Mcp-Session-Id"] = session
    body = {"jsonrpc": "2.0", "method": method}
    if params is not None:
        body["params"] = params
    if not notify:
        body["id"] = 1
    req = urllib.request.Request(
        cfg["url"], data=json.dumps(body).encode("utf-8"), headers=headers, method="POST"
    )
    try:
        with urllib.request.urlopen(req, timeout=180) as resp:
            raw = resp.read().decode("utf-8", "replace")
            sid = resp.headers.get("Mcp-Session-Id") or session
    except urllib.error.HTTPError as e:
        print("HTTP", e.code, e.read().decode("utf-8", "replace")[:800], file=sys.stderr)
        raise SystemExit(2)
    if notify or not raw.strip():
        return None, sid
    # 兼容 JSON 与 SSE 两种响应
    payload = None
    for line in raw.splitlines():
        line = line.strip()
        if line.startswith("data:"):
            line = line[5:].strip()
        if line.startswith("{"):
            try:
                obj = json.loads(line)
            except json.JSONDecodeError:
                continue
            if "result" in obj or "error" in obj:
                payload = obj
    if payload is None:
        try:
            payload = json.loads(raw)
        except json.JSONDecodeError:
            print("无法解析响应:", raw[:500], file=sys.stderr)
            raise SystemExit(2)
    if "error" in payload:
        print("MCP 错误:", json.dumps(payload["error"], ensure_ascii=False)[:800], file=sys.stderr)
        raise SystemExit(3)
    return payload.get("result"), sid


def call(name, arguments):
    _, sid = rpc("initialize", {
        "protocolVersion": "2025-03-26",
        "capabilities": {},
        "clientInfo": {"name": "lotusplayer-cloud-verify", "version": "1.0"},
    })
    rpc("notifications/initialized", {}, session=sid, notify=True)
    result, _ = rpc("tools/call", {"name": name, "arguments": arguments}, session=sid)
    return result


def main():
    if len(sys.argv) < 2:
        raise SystemExit(__doc__)
    cmd = sys.argv[1]
    if cmd == "list-tools":
        result, sid = rpc("initialize", {
            "protocolVersion": "2025-03-26", "capabilities": {},
            "clientInfo": {"name": "lotusplayer-cloud-verify", "version": "1.0"},
        })
        rpc("notifications/initialized", {}, session=sid, notify=True)
        result, _ = rpc("tools/list", {}, session=sid)
        for t in result.get("tools", []):
            print(" ", t["name"])
        return
    if cmd == "call" and len(sys.argv) >= 4:
        with open(sys.argv[3], encoding="utf-8") as f:
            args = json.load(f)
        result = call(sys.argv[2], args)
        text = json.dumps(result, ensure_ascii=False)
        print(text[:4000])
        return
    raise SystemExit(__doc__)


if __name__ == "__main__":
    main()
