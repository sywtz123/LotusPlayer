import SwiftUI

struct HistoryView: View {
    @EnvironmentObject private var history: HistoryStore
    @EnvironmentObject private var library: PlaylistStore
    let onPlay: (VideoSource) -> Void

    @State private var showClearConfirm = false

    var body: some View {
        NavigationStack {
            Group {
                if history.records.isEmpty {
                    EmptyStateView(
                        systemImage: "clock.badge.questionmark",
                        title: NSLocalizedString("history.empty.title", comment: ""),
                        message: NSLocalizedString("history.empty.message", comment: "")
                    )
                } else {
                    List {
                        ForEach(history.records) { record in
                            Button { onPlay(resolve(record)) } label: {
                                HistoryRow(record: record)
                            }
                            .buttonStyle(.plain)
                            .swipeActions {
                                Button(role: .destructive) { history.remove(record) } label: {
                                    Label("history.delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle(Text("history.title"))
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("history.clear") { showClearConfirm = true }
                        .disabled(history.records.isEmpty)
                }
            }
            .alert("history.clear", isPresented: $showClearConfirm) {
                Button("common.delete", role: .destructive) { history.clear() }
                Button("common.cancel", role: .cancel) {}
            } message: {
                Text("history.clear.confirm")
            }
        }
    }

    /// 历史里的源可能已被删除，此时按记录重建一个临时源用于播放。
    private func resolve(_ record: HistoryRecord) -> VideoSource {
        if let source = library.source(withID: record.sourceID) { return source }
        return VideoSource(title: record.title,
                           urlString: record.urlString,
                           isLive: record.isLive)
    }
}

private struct HistoryRow: View {
    let record: HistoryRecord

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: record.isLive ? "dot.radiowaves.left.and.right" : "play.circle")
                .font(.title3).foregroundStyle(Color.accentColor)
                .frame(width: 36)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 5) {
                Text(record.title).font(.body).lineLimit(1)
                if !record.isLive, record.duration > 0 {
                    ProgressView(value: record.progress)
                        .tint(Color.accentColor)
                    Text(String(format: NSLocalizedString("history.progress", comment: ""),
                                Int(record.progress * 100)) + " · " + record.lastPosition.playbackTimeString)
                        .font(.caption).foregroundStyle(.secondary)
                } else {
                    Text("history.live").font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 4)
            Text(record.playedAt, style: .relative)
                .font(.caption2).foregroundStyle(.tertiary)
                .lineLimit(1)
        }
        .contentShape(Rectangle())
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityHint(Text("player.play"))
    }
}
