import Foundation
import SwiftUI

/// 播放历史：本地持久化，最多保留 100 条，同一视频源只保留最新一条。
final class HistoryStore: ObservableObject {
    @Published private(set) var records: [HistoryRecord] = []

    private let fileName = "history.json"
    private let limit = 100

    init() {
        records = FileStore.load([HistoryRecord].self, from: fileName) ?? []
    }

    func record(for urlString: String) -> HistoryRecord? {
        records.first { $0.urlString == urlString }
    }

    func upsert(source: VideoSource, position: TimeInterval, duration: TimeInterval) {
        records.removeAll { $0.urlString == source.urlString }
        let item = HistoryRecord(
            sourceID: source.id,
            title: source.title,
            urlString: source.urlString,
            isLive: source.isLive,
            lastPosition: source.isLive ? 0 : max(0, position),
            duration: source.isLive ? 0 : max(0, duration)
        )
        records.insert(item, at: 0)
        if records.count > limit { records = Array(records.prefix(limit)) }
        persist()
    }

    func remove(_ record: HistoryRecord) {
        records.removeAll { $0.id == record.id }
        persist()
    }

    func clear() {
        records.removeAll()
        persist()
    }

    private func persist() {
        FileStore.save(records, to: fileName)
    }
}

extension TimeInterval {
    /// mm:ss 或 hh:mm:ss，用于播放器和历史列表。
    var playbackTimeString: String {
        guard isFinite, self >= 0 else { return "--:--" }
        let total = Int(rounded())
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s)
                     : String(format: "%02d:%02d", m, s)
    }
}
