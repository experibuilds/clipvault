import UIKit
import UniformTypeIdentifiers

/// Reads images from the system clipboard, however the source app put them there
/// (raw image data, HEIC/PNG/JPEG, or a file URL pointing at an image).
@MainActor
enum ClipboardReader {
    /// Metadata-only check (no paste prompt): could the clipboard hold an image?
    static var mayContainImage: Bool {
        let pb = UIPasteboard.general
        if pb.hasImages { return true }
        return pb.types.contains { identifier in
            guard let type = UTType(identifier) else { return false }
            return type.conforms(to: .image) || type.conforms(to: .fileURL)
        }
    }

    /// Returns the clipboard image as a clip, or nil if there isn't a readable image.
    static func readImage() async -> IncomingClip? {
        let pb = UIPasteboard.general
        if let image = pb.image, let encoded = ItemLoader.encode(image) {
            return .image(full: encoded.full, thumbnail: encoded.thumb)
        }
        for provider in pb.itemProviders {
            if let clip = await ItemLoader.load(provider), case .image = clip {
                return clip
            }
        }
        return nil
    }
}
