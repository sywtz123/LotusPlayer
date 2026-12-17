import SwiftUI

enum AppTab: Hashable { case library, history, settings }

/// 根导航：三个 Tab + 全屏播放器入口。
struct RootView: View {
    @EnvironmentObject private var library: PlaylistStore
    @EnvironmentObject private var history: HistoryStore
    @EnvironmentObject private var engine: PlayerEngine

    @State private var tab: AppTab = .library
    @State private var activeSource: VideoSource?

    var body: some View {
        TabView(selection: $tab) {
            LibraryView { play($0) }
                .tabItem { Label("tab.library", systemImage: "rectangle.stack") }
                .tag(AppTab.library)

            HistoryView { play($0) }
                .tabItem { Label("tab.history", systemImage: "clock") }
                .tag(AppTab.history)

            SettingsView()
                .tabItem { Label("tab.settings", systemImage: "gearshape") }
                .tag(AppTab.settings)
        }
        .fullScreenCover(item: $activeSource) { source in
            PlayerScreen(source: source)
                .environmentObject(library)
                .environmentObject(history)
                .environmentObject(engine)
        }
    }

    private func play(_ source: VideoSource) {
        activeSource = source
    }
}
