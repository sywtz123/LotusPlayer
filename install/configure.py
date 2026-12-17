#!/usr/bin/env python3
"""把工程里的占位 Bundle ID 换成你自己的唯一 ID，避免签名时冲突。

用法:
    python3 install/configure.py com.zhangsan.lotusplayer

会同步替换 Xcode 工程 (pbxproj)、XcodeGen 描述 (project.yml) 与上架元数据。
在 Windows Git Bash 中若 python3 不可用，改用 python。
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
OLD = "com.example.lotusplayer"
TARGETS = [
    "ios/LotusPlayer.xcodeproj/project.pbxproj",
    "ios/project.yml",
    "store-listing/app-store/metadata.json",
]


def main() -> int:
    if len(sys.argv) != 2:
        print("用法: python3 install/configure.py <你的唯一BundleID>", file=sys.stderr)
        print("示例: python3 install/configure.py com.zhangsan.lotusplayer", file=sys.stderr)
        return 2

    new = sys.argv[1].strip()
    if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9.-]*", new) or len(new.split(".")) < 3:
        print("❌ Bundle ID 格式不合法：只含字母/数字/点/连字符，且至少三段，如 com.zhangsan.lotusplayer", file=sys.stderr)
        return 2
    if new == OLD or "example" in new.lower():
        print("❌ 不能继续使用占位 ID；请换成与你相关、全球唯一的 ID", file=sys.stderr)
        return 2

    # 任一工程描述里已有别的自定义 ID 时拒绝覆盖，避免本地/CI/真机签名不一致
    for rel in ("ios/LotusPlayer.xcodeproj/project.pbxproj", "ios/project.yml"):
        path = ROOT / rel
        if not path.exists():
            continue
        match = re.search(r"PRODUCT_BUNDLE_IDENTIFIER\s*[:=]\s*([^\s;#]+)",
                          path.read_text(encoding="utf-8"))
        if match:
            current = match.group(1).strip('"').removesuffix(".tests")
            if current != OLD and current != new:
                print(f"❌ {rel} 当前 Bundle ID 是 {current}，与本次传入的 {new} 不一致。", file=sys.stderr)
                print("   请保持 Xcode、configure.py 与 GitHub Actions 使用同一个 ID。", file=sys.stderr)
                return 3

    changed = []
    for rel in TARGETS:
        path = ROOT / rel
        if not path.exists():
            continue
        text = path.read_text(encoding="utf-8")
        # 精确替换主 ID；测试 target 的 .tests 后缀同步处理
        updated = text.replace(OLD + ".tests", new + ".tests").replace(OLD, new)
        if updated != text:
            path.write_text(updated, encoding="utf-8")
            changed.append(rel)
        else:
            print(f"  · 已配置或无需改动: {rel}")

    print(f"✅ Bundle ID -> {new}")
    for rel in changed:
        print(f"  ✎ {rel}")
    print("下一步（二选一）:")
    print("  · Mac/Xcode: 用 Xcode 打开 ios/LotusPlayer.xcodeproj，Signing & Capabilities 选自己的 Team → Run")
    print("  · Windows: 推到 GitHub 运行 build-unsigned-ipa workflow 后侧载，详见 install/README.md")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
