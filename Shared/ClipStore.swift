import Foundation
import SwiftData

/// Something coming in from the clipboard, a Shortcut or the share sheet.
enum IncomingClip {
    case text(String)
    case link(String)
    case image(full: Data, thumbnail: Data)
}

/// On-device SwiftData store living in the shared App Group container.
/// No CloudKit, no network.
@MainActor
enum ClipStore {
    private static var cached: ModelContainer?

    static func container() throws -> ModelContainer {
        if let cached { return cached }
        let schema = Schema([ClipItem.self])
        let config = ModelConfiguration(
            "ClipVault",
            schema: schema,
            isStoredInMemoryOnly: false,
            allowsSave: true,
            groupContainer: .identifier(AppGroup.id),
            cloudKitDatabase: .none
        )
        let container = try ModelContainer(for: schema, configurations: [config])
        cached = container
        return container
    }

    /// Convenience for intents / extensions: a fresh context on the shared container.
    static func newContext() throws -> ModelContext {
        ModelContext(try container())
    }

    // MARK: Saving

    /// Saves a clip. Duplicate text/links are bumped to the top instead of stored twice.
    @discardableResult
    static func save(_ clip: IncomingClip, source: String, in context: ModelContext) throws -> ClipItem {
        let item: ClipItem
        switch clip {
        case .text(let value), .link(let value):
            let kind: ClipKind
            if case .link = clip { kind = .link } else { kind = Self.looksLikeLink(value) ? .link : .text }
            let kindRaw = kind.rawValue
            let existing = try context.fetch(FetchDescriptor<ClipItem>(
                predicate: #Predicate { $0.text == value && $0.kindRaw == kindRaw }
            ))
            if let first = existing.first {
                first.createdAt = Date()
                item = first
            } else {
                item = ClipItem(kind: kind, text: value, source: source)
                context.insert(item)
            }
        case .image(let full, let thumb):
            item = ClipItem(kind: .image, imageData: full, thumbnailData: thumb, source: source)
            context.insert(item)
        }
        try prune(context)
        try context.save()
        return item
    }

    static func looksLikeLink(_ s: String) -> Bool {
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.contains(" "), !t.contains("\n"),
              let url = URL(string: t), let scheme = url.scheme?.lowercased() else { return false }
        return (scheme == "http" || scheme == "https") && url.host != nil
    }

    // MARK: Housekeeping

    /// Applies auto-delete (unpinned only). Default is Never; there is no item cap.
    static func prune(_ context: ModelContext) throws {
        let days = AppGroup.defaults.integer(forKey: SettingsKeys.autoDeleteDays)
        if days > 0, let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: Date()) {
            try context.delete(model: ClipItem.self, where: #Predicate {
                $0.isPinned == false && $0.createdAt < cutoff
            })
        }
    }

    static func clearAll(keepPinned: Bool, in context: ModelContext) throws {
        if keepPinned {
            try context.delete(model: ClipItem.self, where: #Predicate { $0.isPinned == false })
        } else {
            try context.delete(model: ClipItem.self)
        }
        try context.save()
    }
}
