import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct HistoryView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \ClipItem.createdAt, order: .reverse) private var items: [ClipItem]

    @State private var search = ""
    @State private var toast: String?
    @State private var showSettings = false
    @State private var showClearDialog = false
    @State private var clipboardHasNew = false

    private var filtered: [ClipItem] {
        let q = search.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return items }
        return items.filter { $0.text.localizedCaseInsensitiveContains(q) || $0.source.localizedCaseInsensitiveContains(q) }
    }
    private var pinned: [ClipItem] { filtered.filter(\.isPinned) }
    private var recent: [ClipItem] { filtered.filter { !$0.isPinned } }

    var body: some View {
        NavigationStack {
            List {
                if search.isEmpty {
                    Section {
                        captureRow
                    } footer: {
                        Text("Tip: set up Back Tap to save without opening the app.")
                    }
                }

                if !pinned.isEmpty {
                    Section("Pinned") {
                        ForEach(pinned) { row($0) }
                    }
                }

                Section(pinned.isEmpty ? "History" : "Recent") {
                    ForEach(recent) { row($0) }
                }
            }
            .overlay {
                if items.isEmpty {
                    ContentUnavailableView("No clips yet",
                                           systemImage: "doc.on.clipboard",
                                           description: Text("Tap Paste above, use the Share sheet, or your Back Tap shortcut."))
                } else if filtered.isEmpty {
                    ContentUnavailableView.search(text: search)
                }
            }
            .searchable(text: $search, prompt: "Search clips")
            .navigationTitle("ClipVault")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showSettings = true } label: { Image(systemName: "gearshape") }
                        .accessibilityLabel("Settings")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Text("\(items.count) items")
                        Button("Clear All…", systemImage: "trash", role: .destructive) { showClearDialog = true }
                    } label: { Image(systemName: "ellipsis.circle") }
                }
            }
            .confirmationDialog("Clear clipboard history?", isPresented: $showClearDialog, titleVisibility: .visible) {
                Button("Clear All (keep pinned)", role: .destructive) { clear(keepPinned: true) }
                Button("Clear Everything", role: .destructive) { clear(keepPinned: false) }
            }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .overlay(alignment: .bottom) { toastView }
            .onAppear(perform: checkClipboard)
            .onReceive(NotificationCenter.default.publisher(for: UIPasteboard.changedNotification)) { _ in checkClipboard() }
        }
    }

    // MARK: Capture

    private var captureRow: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(clipboardHasNew ? "New on your clipboard" : "Save current clipboard")
                    .font(.headline)
                Text("Text, links or images")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            PasteButton(supportedContentTypes: [.image, .fileURL, .url, .plainText, .text]) { providers in
                Task { @MainActor in await capture(providers) }
            }
            .labelStyle(.titleAndIcon)
            .buttonBorderShape(.capsule)
        }
        .padding(.vertical, 4)
    }

    /// Reading only metadata (no paste prompt): is there something we haven't captured yet?
    private func checkClipboard() {
        let pb = UIPasteboard.general
        let last = AppGroup.defaults.integer(forKey: SettingsKeys.lastCapturedChangeCount)
        clipboardHasNew = (pb.hasStrings || pb.hasURLs || pb.hasImages) && pb.changeCount != last
    }

    @MainActor
    private func capture(_ providers: [NSItemProvider]) async {
        if PasteboardGuard.clipboardIsConcealed {
            show("Skipped — marked as a password")
            return
        }
        let clips = await ItemLoader.load(providers)
        guard !clips.isEmpty else { show("Nothing to save"); return }
        do {
            for clip in clips { try ClipStore.save(clip, source: "App", in: context) }
            AppGroup.defaults.set(UIPasteboard.general.changeCount, forKey: SettingsKeys.lastCapturedChangeCount)
            clipboardHasNew = false
            show("Saved")
        } catch {
            show("Couldn't save: \(error.localizedDescription)")
        }
    }

    // MARK: Rows

    private func row(_ item: ClipItem) -> some View {
        Button { copy(item) } label: { ClipRow(item: item) }
            .buttonStyle(.plain)
            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                Button(role: .destructive) { delete(item) } label: { Label("Delete", systemImage: "trash") }
            }
            .swipeActions(edge: .leading) {
                Button { togglePin(item) } label: {
                    Label(item.isPinned ? "Unpin" : "Pin", systemImage: item.isPinned ? "pin.slash" : "pin")
                }
                .tint(.orange)
            }
            .contextMenu {
                Button("Copy", systemImage: "doc.on.doc") { copy(item) }
                if item.kind != .image {
                    ShareLink(item: item.text) { Label("Share", systemImage: "square.and.arrow.up") }
                }
                Button(item.isPinned ? "Unpin" : "Pin", systemImage: item.isPinned ? "pin.slash" : "pin") { togglePin(item) }
                Button("Delete", systemImage: "trash", role: .destructive) { delete(item) }
            }
    }

    private func copy(_ item: ClipItem) {
        switch item.kind {
        case .image:
            if let data = item.imageData { UIPasteboard.general.setData(data, forPasteboardType: UTType.jpeg.identifier) }
        case .link:
            if let url = URL(string: item.text) { UIPasteboard.general.url = url } else { UIPasteboard.general.string = item.text }
        case .text:
            UIPasteboard.general.string = item.text
        }
        // Don't flag our own copy as "new on clipboard".
        AppGroup.defaults.set(UIPasteboard.general.changeCount, forKey: SettingsKeys.lastCapturedChangeCount)
        clipboardHasNew = false
        show("Copied")
    }

    private func togglePin(_ item: ClipItem) {
        withAnimation { item.isPinned.toggle() }
        try? context.save()
    }

    private func delete(_ item: ClipItem) {
        withAnimation { context.delete(item) }
        try? context.save()
    }

    private func clear(keepPinned: Bool) {
        do { try ClipStore.clearAll(keepPinned: keepPinned, in: context); show("Cleared") }
        catch { show("Couldn't clear: \(error.localizedDescription)") }
    }

    // MARK: Toast

    @ViewBuilder private var toastView: some View {
        if let toast {
            Text(toast)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 16).padding(.vertical, 10)
                .background(.thinMaterial, in: Capsule())
                .padding(.bottom, 24)
                .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    private func show(_ message: String) {
        withAnimation { toast = message }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.6))
            withAnimation { if toast == message { toast = nil } }
        }
    }
}

struct ClipRow: View {
    let item: ClipItem

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            if item.kind == .image, let data = item.thumbnailData, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable().scaledToFill()
                    .frame(width: 64, height: 64)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            } else {
                Image(systemName: item.kind == .link ? "link" : "text.alignleft")
                    .foregroundStyle(.tint)
                    .frame(width: 22)
                    .padding(.top, 2)
            }
            VStack(alignment: .leading, spacing: 4) {
                if item.kind == .image {
                    Text("Image").font(.body.weight(.medium))
                } else {
                    Text(item.text)
                        .lineLimit(3)
                        .foregroundStyle(item.kind == .link ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                }
                HStack(spacing: 6) {
                    if item.isPinned { Image(systemName: "pin.fill").foregroundStyle(.orange) }
                    Text(item.createdAt, format: .relative(presentation: .named))
                    if !item.source.isEmpty { Text("· \(item.source)") }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
        .padding(.vertical, 2)
    }
}
