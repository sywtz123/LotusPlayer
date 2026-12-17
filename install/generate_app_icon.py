#!/usr/bin/env python3
"""在云端 runner 上生成 1024x1024 占位应用图标。

GitHub MCP 只支持推送文本文件，因此二进制 PNG 不入库，改由 CI 在编译前生成本地文件。
本地工程里已有同一张 PNG（Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png），
二者像素一致；此脚本让「推送文本文件 → 云端完整编译」这条链路自洽。
"""
import pathlib
import struct
import zlib

ROOT = pathlib.Path(__file__).resolve().parents[1]
OUT = ROOT / "ios/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png"

W = H = 1024
BG = (13, 18, 27)
ACCENT = (60, 95, 200)
LEFT, RIGHT, CY, HALF = 316, 708, 512, 226


def inside(x, y):
    if not (LEFT <= x <= RIGHT):
        return False
    t = (x - LEFT) / (RIGHT - LEFT)
    return abs(y - CY) <= HALF * t


def chunk(tag, data):
    return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)


def main():
    if OUT.exists():
        print("图标已存在，跳过生成:", OUT)
        return
    rows = bytearray()
    for y in range(H):
        rows.append(0)
        for x in range(W):
            d = ((x - 512) ** 2 + (y - 512) ** 2) ** 0.5 / 724.0
            c = (int(BG[0] + 11 * (1 - d)), int(BG[1] + 11 * (1 - d)), int(BG[2] + 26 * (1 - d)))
            if inside(x, y):
                c = ACCENT
            rows += bytes((*c, 255))
    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", W, H, 8, 6, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(bytes(rows), 9))
    png += chunk(b"IEND", b"")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_bytes(png)
    print("已生成占位图标:", OUT, len(png), "bytes")


if __name__ == "__main__":
    main()
