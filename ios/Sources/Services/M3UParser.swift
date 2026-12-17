import Foundation

/// M3U / M3U8 播放列表解析器（仅解析文本，不下载任何媒体内容）。
/// 支持 #EXTM3U、#EXTINF 的 tvg-name / group-title 属性、#EXTGRP、注释与 CRLF。
enum M3UParser {
    struct Result {
        var sources: [VideoSource]
        var skippedLines: Int
    }

    static func parse(_ text: String, defaultGroup: String = "") -> Result {
        let normalized = text
            .replacingOccurrences(of: "\u{FEFF}", with: "")
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
        let lines = normalized.split(separator: "\n", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }

        var sources: [VideoSource] = []
        var pendingTitle: String?
        var pendingGroup = defaultGroup
        var skipped = 0
        var seen = Set<String>()

        for line in lines where !line.isEmpty {
            if line.hasPrefix("#EXTINF") {
                let info = String(line.dropFirst("#EXTINF".count))
                pendingTitle = displayTitle(from: info)
                pendingGroup = attribute("group-title", in: info) ?? defaultGroup
                continue
            }
            if line.hasPrefix("#EXTGRP") {
                pendingGroup = String(line.dropFirst("#EXTGRP".count))
                    .trimmingCharacters(in: .whitespaces.union(CharacterSet(charactersIn: ":")))
                continue
            }
            if line.hasPrefix("#") { continue } // 其余扩展标签与注释

            guard let url = URL(string: line),
                  let scheme = url.scheme?.lowercased(),
                  ["http", "https"].contains(scheme) else {
                skipped += 1
                pendingTitle = nil
                pendingGroup = defaultGroup
                continue
            }
            if seen.contains(line) {
                pendingTitle = nil
                pendingGroup = defaultGroup
                continue
            }
            seen.insert(line)

            sources.append(VideoSource(
                title: pendingTitle ?? url.lastPathComponent,
                urlString: line,
                group: pendingGroup,
                // HLS 无法区分直播与点播，先按直播处理；用户可在编辑页关闭
                isLive: line.lowercased().contains(".m3u8")
            ))
            pendingTitle = nil
            pendingGroup = defaultGroup
        }
        return Result(sources: sources, skippedLines: skipped)
    }

    /// #EXTINF:-1 tvg-name="..." group-title="...",显示名称
    private static func displayTitle(from info: String) -> String? {
        guard let comma = info.firstIndex(of: ",") else { return nil }
        let name = String(info[info.index(after: comma)...]).trimmingCharacters(in: .whitespaces)
        return name.isEmpty ? nil : name
    }

    private static func attribute(_ key: String, in info: String) -> String? {
        let pattern = "\(key)=\"([^\"]*)\""
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: info, range: NSRange(info.startIndex..., in: info)),
              let range = Range(match.range(at: 1), in: info) else { return nil }
        let value = String(info[range]).trimmingCharacters(in: .whitespaces)
        return value.isEmpty ? nil : value
    }
}
