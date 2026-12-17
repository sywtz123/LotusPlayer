import Foundation

/// 本机文件存储：播放列表 / 历史 / 通过文件导入的本地视频。
enum FileStore {
    static var applicationSupport: URL? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
    }

    static var localVideosDirectory: URL? {
        guard let base = applicationSupport else { return nil }
        return base.appendingPathComponent("LocalVideos", isDirectory: true)
    }

    static func storeURL(_ fileName: String) -> URL? {
        guard let base = applicationSupport else { return nil }
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        return base.appendingPathComponent(fileName)
    }

    static func load<T: Decodable>(_ type: T.Type, from fileName: String) -> T? {
        guard let url = storeURL(fileName),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    static func save<T: Encodable>(_ value: T, to fileName: String) {
        guard let url = storeURL(fileName) else { return }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted]
        guard let data = try? encoder.encode(value) else { return }
        try? data.write(to: url, options: .atomic)
    }

    /// 将「文件」App 选中的视频安全复制到 App 沙盒，返回 local: 相对引用。
    static func copyLocalVideo(from url: URL) throws -> String {
        guard let dir = localVideosDirectory else { throw PlayerError.importFailed("no sandbox dir") }
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let name = "\(UUID().uuidString)-\(url.lastPathComponent)"
        let dest = dir.appendingPathComponent(name)
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        try FileManager.default.copyItem(at: url, to: dest)
        return "local:\(name)"
    }
}
