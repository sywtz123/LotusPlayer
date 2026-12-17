import SwiftUI

struct LibraryView: View {
    @EnvironmentObject private var library: PlaylistStore
    let onPlay: (VideoSource) -> Void

    @State private var query = ""
    @State private var showAdd = false
    @State private var showImport = false
    @State private var editing: VideoSource?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if let error = library.lastError {
                    ErrorBanner(error: error) { library.lastError = nil }
                        .padding(.top, 8)
                }
                content
            }
            .navigationTitle(Text("library.title"))
            .searchable(text: $query, prompt: Text("library.search"))
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 4) {
                        Button { showImport = true } label: {
                            Image(systemName: "square.and.arrow.down")
                        }
                        .accessibilityLabel(Text("library.import"))
                        Button { showAdd = true } label: {
                            Image(systemName: "plus")
                        }
                        .accessibilityLabel(Text("library.add"))
                    }
                }
            }
            .sheet(isPresented: $showAdd) {
                AddSourceView(editing: nil)
            }
            .sheet(item: $editing) { source in
                AddSourceView(editing: source)
            }
            .sheet(isPresented: $showImport) {
                ImportPlaylistView()
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if library.sources.isEmpty {
            EmptyStateView(
                systemImage: "rectangle.stack.badge.plus",
                title: NSLocalizedString("library.empty.title", comment: ""),
                message: NSLocalizedString("library.empty.message", comment: ""),
                primaryTitle: NSLocalizedString("library.empty.add", comment: ""),
                primaryAction: { showAdd = true },
                secondaryTitle: NSLocalizedString("library.empty.import", comment: ""),
                secondaryAction: { showImport = true }
            )
        } else if sections.isEmpty {
            EmptyStateView(
                systemImage: "magnifyingglass",
                title: NSLocalizedString("library.search.empty.title", comment: ""),
                message: NSLocalizedString("library.search.empty.message", comment: "")
            )
        } else {
            List {
                ForEach(sections) { section in
                    Section {
                        ForEach(section.items) { source in
                            Button { onPlay(source) } label: {
                                SourceRow(source: source)
                            }
                            .buttonStyle(.plain)
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) { library.delete(source) } label: {
                                    Label("library.delete", systemImage: "trash")
                                }
                                Button { editing = source } label: {
                                    Label("common.edit", systemImage: "pencil")
                                }
                                .tint(.blue)
                            }
                            .contextMenu {
                                Button { onPlay(source) } label: { Label("player.play", systemImage: "play") }
                                Button { editing = source } label: { Label("common.edit", systemImage: "pencil") }
                                Button(role: .destructive) { library.delete(source) } label: {
                                    Label("library.delete", systemImage: "trash")
                                }
                            }
                        }
                    } header: {
                        Text(section.group)
                    }
                }
            }
            .listStyle(.insetGrouped)
        }
    }

    private var sections: [SourceSection] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return library.grouped }
        let hits = library.search(trimmed)
        return hits.isEmpty ? []
            : [SourceSection(group: NSLocalizedString("library.search.results", comment: ""), items: hits)]
    }
}

private struct SourceRow: View {
    let source: VideoSource

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 8).fill(Color.accentColor.opacity(0.12))
                Image(systemName: source.isLive ? "dot.radiowaves.left.and.right" : "play.rectangle.fill")
                    .foregroundStyle(Color.accentColor)
            }
            .frame(width: 44, height: 44)
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(source.title).font(.body).lineLimit(1)
                HStack(spacing: 6) {
                    if source.isLive {
                        Text("library.live").font(.caption2).foregroundStyle(.red)
                    }
                    Text(source.urlString)
                        .font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityHint(Text("player.play"))
    }
}
