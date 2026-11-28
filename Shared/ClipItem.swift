import Foundation
import SwiftData

enum ClipKind: String, Codable {
    case text, link, image
}

@Model
final class ClipItem {
    var id: UUID = UUID()
    var createdAt: Date = Date()
    var kindRaw: String = ClipKind.text.rawValue
    /// Text or URL string. Empty for images.
    var text: String = ""
    @Attribute(.externalStorage) var imageData: Data?
    /// Small JPEG (~240px) so the keyboard never has to load full images.
    @Attribute(.externalStorage) var thumbnailData: Data?
    var isPinned: Bool = false
    /// "App", "Shortcut", "Share"
    var source: String = ""

    init(kind: ClipKind, text: String = "", imageData: Data? = nil, thumbnailData: Data? = nil, source: String) {
        self.id = UUID()
        self.createdAt = Date()
        self.kindRaw = kind.rawValue
        self.text = text
        self.imageData = imageData
        self.thumbnailData = thumbnailData
        self.source = source
    }

    var kind: ClipKind { ClipKind(rawValue: kindRaw) ?? .text }
}
