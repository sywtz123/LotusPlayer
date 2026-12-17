import SwiftUI
import UniformTypeIdentifiers

/// 导入 M3U / M3U8 播放列表：支持粘贴文本与选择本地文件，导入前可预览解析结果。
struct ImportPlaylistView: View {
    enum Mode: Hashable { case text, file }

    @EnvironmentObject private var library: PlaylistStore
    @Environment(\.dismiss) private var dismiss

    @State private var mode: Mode = .text
    @State private var text = ""
    @State private var fileName: String?
    @State private var append = true
    @State private var error: PlayerError?
    @State private var showFileImporter = false
    private struct ImportResult: Identifiable {
        let id = UUID()
        let count: Int
    }

    @State private var importResult: ImportResult?

    private static let allowedTypes: [UTType] = {
        var types: [UTType] = [.plainText, .text, .data]
        types += ["m3u", "m3u8", "txt"].compactMap { UTType(filenameExtension: $0) }
        return types
    }()

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("import.mode", selection: $mode) {
                        Text("import.mode.text").tag(Mode.text)
                        Text("import.mode.file").tag(Mode.file)
                    }
                    .pickerStyle(.segmented)
                }

                if mode == .text {
                    Section {
                        TextEditor(text: $text)
                            .frame(minHeight: 180)
                            .font(.caption.monospaced())
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .overlay(alignment: .topLeading) {
                                if text.isEmpty {
                                    Text("import.placeholder")
                                        .font(.caption).foregroundStyle(.secondary)
                                        .padding(.top, 8).padding(.leading, 4)
                                        .allowsHitTesting(false)
                                }
                            }
                        Button {
                            text = BundleSources.samplePlaylist
                            fileName = nil
                        } label: {
                            Label("import.sample", systemImage: "doc.badge.plus")
                        }
                    }
                } else {
                    Section {
                        Button { showFileImporter = true } label: {
                            Label("import.file", systemImage: "folder")
                        }
                        if let fileName { Text(fileName).font(.caption).foregroundStyle(.secondary) }
                    }
                }

                Section {
                    Text(String(format: NSLocalizedString("import.preview", comment: ""), parsed.sources.count))
                        .font(.subheadline)
                    if parsed.skippedLines > 0 {
                        Text(String(format: NSLocalizedString("import.skipped", comment: ""), parsed.skippedLines))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Picker("import.option", selection: $append) {
                        Text("import.option.append").tag(true)
                        Text("import.option.replace").tag(false)
                    }
                    .pickerStyle(.inline)
                } header: { Text("import.preview.title") }

                if let error {
                    Section { ErrorBanner(error: error) { self.error = nil }
                        .listRowInsets(EdgeInsets()) }
                }
            }
            .navigationTitle(Text("import.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("common.cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("import.confirm", action: confirm)
                        .fontWeight(.semibold)
                        .disabled(parsed.sources.isEmpty)
                }
            }
            .fileImporter(isPresented: $showFileImporter,
                          allowedContentTypes: Self.allowedTypes,
                          allowsMultipleSelection: false) { result in
                handleFile(result)
            }
            .alert(item: $importResult) { result in
                Alert(title: Text("import.done"),
                      message: Text(String(format: NSLocalizedString("import.done.message", comment: ""), result.count)),
                      dismissButton: .default(Text("common.ok")) { dismiss() })
            }
        }
    }

    private var parsed: M3UParser.Result { M3UParser.parse(text) }

    private func confirm() {
        error = nil
        guard !parsed.sources.isEmpty else {
            error = .playlistParseFailed("no valid URL"); return
        }
        let count = library.importSources(parsed.sources, append: append)
        importResult = ImportResult(count: count)
    }

    private func handleFile(_ result: Result<[URL], Error>) {
        switch result {
        case .failure:
            error = .importFailed("file access denied")
        case .success(let urls):
            guard let url = urls.first else { return }
            let accessing = url.startAccessingSecurityScopedResource()
            defer { if accessing { url.stopAccessingSecurityScopedResource() } }
            do {
                text = try String(contentsOf: url, encoding: .utf8)
                fileName = url.lastPathComponent
                error = nil
            } catch {
                self.error = .importFailed("\(error)")
            }
        }
    }
}
