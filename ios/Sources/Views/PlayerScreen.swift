import AVFoundation
import SwiftUI

/// 全屏播放页：以 fullScreenCover 呈现，管理加载/错误/空状态、续播、清晰度与源切换。
struct PlayerScreen: View {
    @EnvironmentObject private var engine: PlayerEngine
    @EnvironmentObject private var history: HistoryStore
    @EnvironmentObject private var library: PlaylistStore
    @Environment(\.dismiss) private var dismiss
    @AppStorage(Prefs.defaultRate) private var defaultRate: Double = 1.0
    @AppStorage(Prefs.autoResume) private var autoResume = true

    @State private var current: VideoSource
    @State private var selectedVariant: QualityVariant?
    @State private var showControls = true
    @State private var showFullscreen = false
    @State private var showSourcePicker = false
    @State private var pendingResume: HistoryRecord?
    @State private var didAppear = false
    @State private var hideWorkItem: DispatchWorkItem?

    init(source: VideoSource) {
        self._current = State(initialValue: source)
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            PlayerLayerView(player: engine.player)
                .ignoresSafeArea()
                .onTapGesture { toggleControls() }

            if engine.status == .idle {
                EmptyStateView(
                    systemImage: "play.slash",
                    title: NSLocalizedString("player.empty.title", comment: ""),
                    message: NSLocalizedString("error.invalidURL.recovery", comment: ""),
                    secondaryTitle: NSLocalizedString("player.close", comment: ""),
                    secondaryAction: close
                )
            } else if showControls {
                PlayerControlsView(
                    engine: engine,
                    source: current,
                    selectedVariantID: selectedVariant?.id,
                    onClose: close,
                    onFullscreen: { showFullscreen = true },
                    onSelectVariant: selectVariant,
                    onSelectSource: { showSourcePicker = true }
                )
                .transition(.opacity)
            }
        }
        .statusBar(hidden: true)
        .persistentSystemOverlays(.hidden)
        .onAppear(perform: start)
        .onChange(of: engine.isPlaying) { playing in
            if playing { scheduleAutoHide() } else { hideWorkItem?.cancel(); showControls = true }
        }
        .alert(item: $pendingResume) { record in
            Alert(
                title: Text("player.resume.title"),
                message: Text(String(format: NSLocalizedString("player.resume.message", comment: ""),
                                     record.lastPosition.playbackTimeString)),
                primaryButton: .default(Text("player.resume.yes")) {
                    engine.play(from: record.lastPosition)
                    pendingResume = nil
                },
                secondaryButton: .cancel(Text("player.resume.no")) {
                    engine.play()
                    pendingResume = nil
                }
            )
        }
        .fullScreenCover(isPresented: $showFullscreen) {
            NativeFullscreenPlayer(player: engine.player, title: current.title)
                .ignoresSafeArea()
        }
        .sheet(isPresented: $showSourcePicker) {
            SourcePickerSheet(currentID: current.id) { picked in
                showSourcePicker = false
                switchSource(picked)
            }
        }
    }

    // MARK: - 行为

    private func start() {
        guard !didAppear else { return }
        didAppear = true
        engine.setRate(Float(defaultRate))
        let resume = autoResume ? history.record(for: current.urlString) : nil
        if let resume, resume.lastPosition > 5, !current.isLive {
            pendingResume = resume
            engine.load(current, autoPlay: false)
        } else {
            engine.load(current, autoPlay: true)
        }
    }

    private func close() {
        saveHistory()
        engine.stop()
        dismiss()
    }

    private func saveHistory() {
        guard engine.status == .ready || engine.status == .failed else { return }
        history.upsert(source: current,
                       position: engine.currentTime,
                       duration: engine.duration)
    }

    private func selectVariant(_ variant: QualityVariant?) {
        selectedVariant = variant
        let url = variant.flatMap { URL(string: $0.urlString) }
        engine.load(current, variantURL: url, autoPlay: true)
    }

    private func switchSource(_ picked: VideoSource) {
        guard picked.id != current.id else { return }
        saveHistory()
        current = picked
        selectedVariant = nil
        engine.setRate(Float(defaultRate))
        engine.load(picked, autoPlay: true)
        showControls = true
    }

    private func toggleControls() {
        withAnimation(.easeInOut(duration: 0.2)) { showControls.toggle() }
        if showControls && engine.isPlaying { scheduleAutoHide() }
    }

    private func scheduleAutoHide() {
        hideWorkItem?.cancel()
        let item = DispatchWorkItem {
            withAnimation { if engine.isPlaying { showControls = false } }
        }
        hideWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 4, execute: item)
    }
}

/// 播放器内切换视频源。
struct SourcePickerSheet: View {
    @EnvironmentObject private var library: PlaylistStore
    @Environment(\.dismiss) private var dismiss
    let currentID: UUID?
    let onSelect: (VideoSource) -> Void

    var body: some View {
        NavigationStack {
            Group {
                if library.sources.isEmpty {
                    EmptyStateView(systemImage: "list.bullet.rectangle",
                                   title: NSLocalizedString("library.empty.title", comment: ""),
                                   message: NSLocalizedString("library.empty.message", comment: ""))
                } else {
                    List(library.sources) { source in
                        Button {
                            onSelect(source)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(source.title).lineLimit(1)
                                    Text(source.groupTitle).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                if source.id == currentID { Image(systemName: "checkmark").foregroundStyle(.blue) }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .navigationTitle(Text("player.sources"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("common.cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
