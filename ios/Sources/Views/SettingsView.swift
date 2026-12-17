import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var library: PlaylistStore
    @EnvironmentObject private var history: HistoryStore
    @AppStorage(Prefs.defaultRate) private var defaultRate: Double = 1.0
    @AppStorage(Prefs.autoResume) private var autoResume = true
    @State private var showResetConfirm = false
    @State private var showClearHistoryConfirm = false

    private let speeds: [Double] = [0.75, 1.0, 1.25, 1.5, 2.0]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("settings.defaultSpeed", selection: $defaultRate) {
                        ForEach(speeds, id: \.self) { value in
                            Text(String(format: "%g×", value)).tag(value)
                        }
                    }
                    Toggle("settings.autoResume", isOn: $autoResume)
                } header: { Text("settings.playback") }
                  footer: { Text("settings.format.notice") }

                Section {
                    Button("settings.resetPlaylist") { showResetConfirm = true }
                    Button("settings.clearHistory") { showClearHistoryConfirm = true }
                        .foregroundStyle(.red)
                } header: { Text("settings.data") }
                .alert("settings.resetPlaylist", isPresented: $showResetConfirm) {
                    Button("common.confirm", role: .destructive) { library.restoreDefaults() }
                    Button("common.cancel", role: .cancel) {}
                } message: { Text("settings.resetPlaylist.confirm") }
                .alert("settings.clearHistory", isPresented: $showClearHistoryConfirm) {
                    Button("common.delete", role: .destructive) { history.clear() }
                    Button("common.cancel", role: .cancel) {}
                } message: { Text("history.clear.confirm") }

                Section {
                    Link("settings.privacy", destination: URL(string: Prefs.privacyPolicyURL)!)
                    Link("settings.support", destination: URL(string: Prefs.supportURL)!)
                    HStack {
                        Text("settings.version")
                        Spacer()
                        Text(versionString).foregroundStyle(.secondary)
                    }
                } header: { Text("settings.about") }
                  footer: { Text("settings.privacy.message") }
            }
            .navigationTitle(Text("settings.title"))
        }
    }

    private var versionString: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }
}
