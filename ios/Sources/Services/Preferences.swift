import Foundation

/// @AppStorage 键集中管理，避免字符串散落。
enum Prefs {
    static let defaultRate = "lotusplayer.defaultRate"
    static let autoResume = "lotusplayer.autoResume"
    static let showDemoSources = "lotusplayer.showDemoSources"
    static let privacyPolicyURL = "https://example.com/privacy"   // 待补充：替换为可访问 URL
    static let supportURL = "https://example.com/support"         // 待补充：替换为可访问 URL
}
