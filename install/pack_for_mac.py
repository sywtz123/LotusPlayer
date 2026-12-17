#!/usr/bin/env python3
"""把当前工程打包成可拷到 Mac 直接打开的 zip（Windows 上也能运行）。

用法:
    python3 install/pack_for_mac.py
    python3 install/pack_for_mac.py --out /path/to/MyPack.zip

特点:
  - 排除构建产物、缓存、签名凭据；.gitignore 等配置保留
  - 为 .sh / .command 设置 Unix 可执行权限（macOS 双击入口可用）
  - 打包后自检：关键文件、脚本权限、zip 完整性
"""
from __future__ import annotations

import argparse
import pathlib
import zipfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
DEFAULT_OUT = ROOT.parent / "LotusPlayer-for-Mac.zip"

EXCLUDE_DIRS = {"__pycache__", "build", "DerivedData", "xcuserdata", ".git"}
EXCLUDE_FILES = {".DS_Store", "Thumbs.db"}
EXCLUDE_SUFFIX = {".pyc", ".ipa", ".xcarchive"}
KEY_FILES = [
    "LotusPlayer/OPEN-ON-MAC.command",
    "LotusPlayer/ios/LotusPlayer.xcodeproj/project.pbxproj",
    "LotusPlayer/ios/LotusPlayer.xcodeproj/project.xcworkspace/contents.xcworkspacedata",
    "LotusPlayer/ios/LotusPlayer.xcodeproj/xcshareddata/xcschemes/LotusPlayer.xcscheme",
    "LotusPlayer/install/open-on-mac.sh",
    "LotusPlayer/install/MAC-BUILD.md",
    "LotusPlayer/install/NO-XCODE-ON-WINDOWS.md",
    "LotusPlayer/install/generate_xcodeproj.py",
]


def main() -> int:
    parser = argparse.ArgumentParser(description="打包 Mac 便携工程")
    parser.add_argument("--out", default=str(DEFAULT_OUT), help="输出 zip 路径")
    args = parser.parse_args()
    out = pathlib.Path(args.out)

    count = 0
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for path in sorted(ROOT.rglob("*")):
            if not path.is_file():
                continue
            rel = path.relative_to(ROOT)
            if any(part in EXCLUDE_DIRS for part in rel.parts):
                continue
            if path.name in EXCLUDE_FILES or path.suffix in EXCLUDE_SUFFIX:
                continue
            arc = "LotusPlayer/" + rel.as_posix()
            info = zipfile.ZipInfo(arc, date_time=(2026, 12, 17, 14, 0, 0))
            info.create_system = 3  # Unix，保留权限位
            mode = 0o755 if path.suffix in (".sh", ".command") else 0o644
            info.external_attr = (0o100000 | mode) << 16
            info.compress_type = zipfile.ZIP_DEFLATED
            z.writestr(info, path.read_bytes())
            count += 1

    with zipfile.ZipFile(out) as z:
        names = set(z.namelist())
        bad = z.testzip()
        missing = [k for k in KEY_FILES if k not in names]
        scripts = [n for n in names if n.endswith((".sh", ".command"))]
        wrong_mode = [n for n in scripts if ((z.getinfo(n).external_attr >> 16) & 0o777) != 0o755]

    print(f"打包完成: {out}")
    print(f"  文件数 {count} | 大小 {out.stat().st_size / 1024:.1f} KB")
    print(f"  可执行脚本 {len(scripts)} 个（权限 755）")
    if bad or missing or wrong_mode:
        print(f"  ❌ 压缩完整性异常: {bad}")
        print(f"  ❌ 缺失关键文件: {missing}")
        print(f"  ❌ 权限异常: {wrong_mode}")
        return 1
    print("  ✅ zip 完整、关键文件齐全、Mac 双击入口权限正确")
    print("  下一步: 拷到 Mac 解压 → 双击 OPEN-ON-MAC.command（Mac 上需先装 Xcode 15+）")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
