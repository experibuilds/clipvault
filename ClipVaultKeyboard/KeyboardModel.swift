import Foundation
import SwiftData
import UIKit
import UniformTypeIdentifiers
import Observation

/// Lightweight copy of a clip so the keyboard never holds full images in memory.
struct KeyboardClip: Identifiable, Hashable {
    let id: UUID
    let kind: ClipKind
    let text: String
    let thumbnail: Data?
    let isPinned: Bool
}

@MainActor
@Observable
final class KeyboardModel {
    var clips: [KeyboardClip] = []
    var hasFullAccess = false
    var needsGlobe = true
    var showPinnedOnly = false
    var toast: String?
    var loadError: String?

    @ObservationIgnored var insertText: (String) -> Void = { _ in }
    @ObservationIgnored var deleteBackward: () -> Void = {}

    static let fetchLimit = 150

    var visibleClips: [KeyboardClip] {
        showPinnedOnly ? clips.filter(\.isPinned) : clips
    }

    /// Re-reads the shared store each time the keyboard appears.
    func reload() {
        // Without Full Access iOS blocks the App Group container — don't even try.
        guard hasFullAccess else { clips = []; return }
        do {
            let context = try ClipStore.newContext()
            var descriptor = FetchDescriptor<ClipItem>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
            descriptor.fetchLimit = Self.fetchLimit
            let recent = try context.fetch(descriptor)

            // Always include every pinned item, even if older than the fetch window.
            let pinned = try context.fetch(FetchDescriptor<ClipItem>(
                predicate: #Predicate { $0.isPinned == true },
                sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
            ))

            var seen = Set<UUID>()
            var result: [KeyboardClip] = []
            for item in pinned + recent where !seen.contains(item.id) {
                seen.insert(item.id)
                result.append(KeyboardClip(id: item.id, kind: item.kind, text: item.text,
                                           thumbnail: item.kind == .image ? item.thumbnailData : nil,
                                           isPinned: item.isPinned))
            }
            clips = result
            loadError = nil
        } catch {
            clips = []
            loadError = error.localizedDescription
        }
    }

    /// Saves whatever is on the clipboard right now (needs Full Access).
    func saveClipboard() {
        guard hasFullAccess else { show("Turn on Full Access first"); return }
        if PasteboardGuard.clipboardIsConcealed { show("Skipped — looks like a password"); return }
        Task { @MainActor in
            let pb = UIPasteboard.general
            var clip: IncomingClip?
            if ClipboardReader.mayContainImage {
                clip = await ClipboardReader.readImage()
            }
            if clip == nil {
                if let url = pb.url, !url.isFileURL {
                    clip = .link(url.absoluteString)
                } else if let text = pb.string?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty {
                    clip = .text(text)
                }
            }
            guard let clip else { show("Clipboard is empty"); return }
            do {
                let context = try ClipStore.newContext()
                try ClipStore.save(clip, source: "Keyboard", in: context)
                showPinnedOnly = false
                reload()
                show("Saved")
            } catch {
                show("Couldn't save")
            }
        }
    }

    func use(_ clip: KeyboardClip) {
        switch clip.kind {
        case .text, .link:
            insertText(clip.text)
        case .image:
            copyImage(id: clip.id)
        }
    }

    /// Keyboards can't insert images, so put it on the clipboard for a normal paste.
    private func copyImage(id: UUID) {
        guard let context = try? ClipStore.newContext(),
              let item = try? context.fetch(FetchDescriptor<ClipItem>(predicate: #Predicate { $0.id == id })).first,
              let data = item.imageData else {
            show("Image not found")
            return
        }
        UIPasteboard.general.setData(data, forPasteboardType: UTType.jpeg.identifier)
        show("Image copied. Long-press the text field → Paste")
    }

    func show(_ message: String) {
        toast = message
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2))
            if toast == message { toast = nil }
        }
    }
}
