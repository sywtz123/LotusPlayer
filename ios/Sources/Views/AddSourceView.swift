import SwiftUI
import UniformTypeIdentifiers

/// 添加 / 编辑视频源，支持网络地址、本地视频文件与多清晰度/备用线路。
struct AddSourceView: View {
    @EnvironmentObject private var library: PlaylistStore
    @Environment(\.dismiss) private var dismiss
    let editing: VideoSource?

    @State private var title: String
    @State private var urlString: String
    @State private var group: String
    @State private var isLive: Bool
    @State private var variants: [QualityVariant]
    @State private var error: PlayerError?
    @State private var showFileImporter = false

    init(editing: VideoSource?) {
        self.editing = editing
        _title = State(initialValue: editing?.title ?? "")
        _urlString = State(initialValue: editing?.urlString ?? "")
        _group = State(initialValue: editing?.group ?? "")
        _isLive = State(initialValue: editing?.isLive ?? false)
        _variants = State(initialValue: editing?.variants ?? [])
    }

    var body: some View {
        NavigationStack {
            Form {
                if let error {
                    Section { ErrorBanner(error: error) { self.error = nil }
                        .listRowInsets(EdgeInsets()) }
                }

                Section {
                    TextField("add.field.title", text: $title)
                        .textInputAutocapitalization(.never)
                    TextField("add.field.url", text: $urlString)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("add.field.group", text: $group)
                    Toggle("add.field.live", isOn: $isLive)
                }

                Section {
                    ForEach($variants) { $variant in
                        VStack(spacing: 6) {
                            TextField("add.variant.label", text: $variant.label)
                            TextField("add.field.url", text: $variant.urlString)
                                .keyboardType(.URL)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .font(.caption)
                        }
                    }
                    .onDelete { variants.remove(atOffsets: $0) }
                    Button {
                        variants.append(QualityVariant(label: "", urlString: ""))
                    } label: {
                        Label("add.variant.add", systemImage: "plus.circle")
                    }
                } header: {
                    Text("add.variants")
                } footer: {
                    Text("add.variants.footer")
                }

                Section {
                    Button {
                        showFileImporter = true
                    } label: {
                        Label("add.local", systemImage: "folder")
                    }
                } footer: {
                    Text("settings.format.notice")
                }
            }
            .navigationTitle(Text(LocalizedStringKey(editing == nil ? "add.title" : "common.edit")))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("common.cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("add.save", action: save).fontWeight(.semibold)
                }
            }
            .fileImporter(isPresented: $showFileImporter,
                          allowedContentTypes: [.movie, .video, .mpeg4Movie, .quickTimeMovie],
                          allowsMultipleSelection: false) { result in
                handleLocalFile(result)
            }
        }
    }

    private func save() {
        error = nil
        guard !title.trimmingCharacters(in: .whitespaces).isEmpty else {
            error = .assetFailed("title required"); return
        }
        if let validation = SourceValidator.validate(title: title, urlString: urlString) {
            error = validation
            return
        }
        let cleaned = variants
            .map { QualityVariant(id: $0.id,
                                  label: $0.label.trimmingCharacters(in: .whitespaces),
                                  urlString: $0.urlString.trimmingCharacters(in: .whitespaces)) }
            .filter { !$0.label.isEmpty && $0.urlString.hasPrefix("http") }

        let value = VideoSource(
            id: editing?.id ?? UUID(),
            title: title.trimmingCharacters(in: .whitespaces),
            urlString: urlString.trimmingCharacters(in: .whitespaces),
            group: group.trimmingCharacters(in: .whitespaces),
            isLive: isLive,
            variants: cleaned,
            addedAt: editing?.addedAt ?? Date()
        )
        if editing != nil {
            library.update(value)
            dismiss()
        } else if library.add(value) {
            dismiss()
        } else {
            error = .duplicateSource
        }
    }

    private func handleLocalFile(_ result: Result<[URL], Error>) {
        switch result {
        case .failure:
            error = .importFailed("file access denied")
        case .success(let urls):
            guard let url = urls.first else { return }
            do {
                let ref = try FileStore.copyLocalVideo(from: url)
                urlString = ref
                if title.isEmpty { title = url.deletingPathExtension().lastPathComponent }
                isLive = false
            } catch {
                self.error = .importFailed("\(error)")
            }
        }
    }
}
