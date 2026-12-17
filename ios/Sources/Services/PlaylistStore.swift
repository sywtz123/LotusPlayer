import Foundation
import SwiftUI

/// 视频源校验：地址格式、scheme 白名单、重复检测。
enum SourceValidator {
    static func validate(title: String, urlString: String) -> PlayerError? {
        guard !title.trimmingCharacters(in: .whitespaces).isEmpty else {
            return .assetFailed("title required")
        }
        let trimmed = urlString.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return .invalidURL }
        if trimmed.hasPrefix("local:") { return nil }
        guard let url = URL(string: trimmed),
              let scheme = url.scheme?.lowercased(),
              !scheme.isEmpty,
              url.host != nil else { return .invalidURL }
        guard ["http", "https"].contains(scheme) else { return .unsupportedScheme }
        return nil
    }

    /// 仅允许 https 时（ATS 要求）给出提示，不强制拦截 http（由 ATS 例外域控制）。
    static var allowsHTTP: Bool { true }
}

/// 分组后的列表段（元组不支持 keypath，故用结构体）。
struct SourceSection: Identifiable, Hashable {
    var id: String { group }
    let group: String
    let items: [VideoSource]
}

/// 播放列表持久化，所有数据仅存本机 Application Support 目录。
final class PlaylistStore: ObservableObject {
    @Published private(set) var sources: [VideoSource] = []
    @Published var lastError: PlayerError?

    private let fileName = "playlist.json"

    init() {
        if let saved = FileStore.load([VideoSource].self, from: fileName) {
            sources = saved
        } else {
            sources = BundleSources.defaults()
            persist()
        }
    }

    var grouped: [SourceSection] {
        let dict = Dictionary(grouping: sources) { $0.groupTitle }
        return dict.keys.sorted().compactMap { key in
            guard let items = dict[key] else { return nil }
            return SourceSection(group: key, items: items.sorted { $0.addedAt < $1.addedAt })
        }
    }

    func search(_ query: String) -> [VideoSource] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return sources }
        return sources.filter {
            $0.title.localizedCaseInsensitiveContains(q) ||
            $0.group.localizedCaseInsensitiveContains(q) ||
            $0.urlString.localizedCaseInsensitiveContains(q)
        }
    }

    @discardableResult
    func add(_ source: VideoSource) -> Bool {
        if sources.contains(where: { $0.urlString == source.urlString }) {
            lastError = .duplicateSource
            return false
        }
        sources.append(source)
        persist()
        return true
    }

    func update(_ source: VideoSource) {
        guard let idx = sources.firstIndex(where: { $0.id == source.id }) else { return }
        sources[idx] = source
        persist()
    }

    func delete(at offsets: IndexSet, in items: [VideoSource]) {
        let ids = offsets.compactMap { items.indices.contains($0) ? items[$0].id : nil }
        sources.removeAll { ids.contains($0.id) }
        persist()
    }

    func delete(_ source: VideoSource) {
        sources.removeAll { $0.id == source.id }
        persist()
    }

    /// 导入 M3U 解析结果；append=false 时替换整张列表。
    @discardableResult
    func importSources(_ incoming: [VideoSource], append: Bool) -> Int {
        var existing = append ? sources : []
        var seen = Set(existing.map { $0.urlString })
        var count = 0
        for var item in incoming {
            if seen.contains(item.urlString) { continue }
            seen.insert(item.urlString)
            item.addedAt = Date()
            existing.append(item)
            count += 1
        }
        sources = existing
        persist()
        return count
    }

    func restoreDefaults() {
        sources = BundleSources.defaults()
        persist()
    }

    func source(withID id: UUID?) -> VideoSource? {
        guard let id else { return nil }
        return sources.first { $0.id == id }
    }

    private func persist() {
        FileStore.save(sources, to: fileName)
    }
}
