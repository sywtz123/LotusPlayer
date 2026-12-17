import Foundation

/// 一个可切换的清晰度 / 备用线路。
struct QualityVariant: Identifiable, Codable, Hashable {
    var id: UUID
    var label: String
    var urlString: String

    init(id: UUID = UUID(), label: String, urlString: String) {
        self.id = id
        self.label = label
        self.urlString = urlString
    }
}

/// 播放列表中的一条视频源。urlString 为主线路；variants 为可选清晰度/备用线路。
struct VideoSource: Identifiable, Codable, Hashable {
    var id: UUID
    var title: String
    var urlString: String
    var group: String
    var isLive: Bool
    var variants: [QualityVariant]
    var addedAt: Date

    init(
        id: UUID = UUID(),
        title: String,
        urlString: String,
        group: String = "",
        isLive: Bool = false,
        variants: [QualityVariant] = [],
        addedAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.urlString = urlString
        self.group = group
        self.isLive = isLive
        self.variants = variants
        self.addedAt = addedAt
    }

    var groupTitle: String { group.isEmpty ? "未分组" : group }

    /// 播放用的 URL：网络地址直接返回；本地文件相对名拼到 Application Support/LocalVideos。
    var resolvedURL: URL? {
        if urlString.hasPrefix("http://") || urlString.hasPrefix("https://") {
            return URL(string: urlString)
        }
        if urlString.hasPrefix("local:") {
            let name = String(urlString.dropFirst("local:".count))
            guard let dir = FileStore.localVideosDirectory else { return nil }
            return dir.appendingPathComponent(name)
        }
        return nil
    }
}

/// 播放历史记录，仅存本机。
struct HistoryRecord: Identifiable, Codable, Hashable {
    var id: UUID
    var sourceID: UUID?
    var title: String
    var urlString: String
    var isLive: Bool
    var lastPosition: TimeInterval
    var duration: TimeInterval
    var playedAt: Date

    init(
        id: UUID = UUID(),
        sourceID: UUID?,
        title: String,
        urlString: String,
        isLive: Bool,
        lastPosition: TimeInterval,
        duration: TimeInterval,
        playedAt: Date = Date()
    ) {
        self.id = id
        self.sourceID = sourceID
        self.title = title
        self.urlString = urlString
        self.isLive = isLive
        self.lastPosition = lastPosition
        self.duration = duration
        self.playedAt = playedAt
    }

    var progress: Double {
        guard duration > 0, !isLive else { return 0 }
        return min(max(lastPosition / duration, 0), 1)
    }
}
