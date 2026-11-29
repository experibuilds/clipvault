import UIKit
import UniformTypeIdentifiers

/// Turns NSItemProviders (PasteButton, share sheet) into IncomingClips.
enum ItemLoader {
    static func load(_ providers: [NSItemProvider]) async -> [IncomingClip] {
        var clips: [IncomingClip] = []
        for provider in providers {
            if let clip = await load(provider) { clips.append(clip) }
        }
        return clips
    }

    static func load(_ provider: NSItemProvider) async -> IncomingClip? {
        // 0. Images first (Photos / Safari copies often carry a URL too)
        if provider.canLoadObject(ofClass: UIImage.self),
           let image = await loadImage(provider),
           let encoded = encode(image) {
            return .image(full: encoded.full, thumbnail: encoded.thumb)
        }
        // 1. Web links
        if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier),
           let item = await loadItem(provider, .url) {
            var url: URL?
            if let u = item as? URL { url = u }
            else if let d = item as? Data { url = URL(dataRepresentation: d, relativeTo: nil) }
            if let url, !url.isFileURL { return .link(url.absoluteString) }
            if let url, url.isFileURL,
               UTType(filenameExtension: url.pathExtension)?.conforms(to: .image) == true,
               let data = try? Data(contentsOf: url), let image = UIImage(data: data),
               let encoded = encode(image) {
                return .image(full: encoded.full, thumbnail: encoded.thumb)
            }
        }
        // 2. Images
        if provider.hasItemConformingToTypeIdentifier(UTType.image.identifier),
           let item = await loadItem(provider, .image) {
            var image: UIImage?
            if let i = item as? UIImage { image = i }
            else if let d = item as? Data { image = UIImage(data: d) }
            else if let u = item as? URL, let d = try? Data(contentsOf: u) { image = UIImage(data: d) }
            if let image, let encoded = encode(image) { return .image(full: encoded.full, thumbnail: encoded.thumb) }
        }
        // 3. Plain text
        for type in [UTType.plainText, UTType.text] where provider.hasItemConformingToTypeIdentifier(type.identifier) {
            if let item = await loadItem(provider, type) {
                var string: String?
                if let s = item as? String { string = s }
                else if let a = item as? NSAttributedString { string = a.string }
                else if let d = item as? Data { string = String(data: d, encoding: .utf8) }
                if let s = string?.trimmingCharacters(in: .whitespacesAndNewlines), !s.isEmpty {
                    return .text(s)
                }
            }
        }
        return nil
    }

    private static func loadImage(_ provider: NSItemProvider) async -> UIImage? {
        await withCheckedContinuation { continuation in
            _ = provider.loadObject(ofClass: UIImage.self) { object, _ in
                continuation.resume(returning: object as? UIImage)
            }
        }
    }

    private static func loadItem(_ provider: NSItemProvider, _ type: UTType) async -> NSSecureCoding? {
        await withCheckedContinuation { continuation in
            provider.loadItem(forTypeIdentifier: type.identifier, options: nil) { item, _ in
                continuation.resume(returning: item)
            }
        }
    }

    /// Full image capped at 1600px, thumbnail at 240px, both JPEG.
    static func encode(_ image: UIImage) -> (full: Data, thumb: Data)? {
        guard let full = resized(image, maxSide: 1600).jpegData(compressionQuality: 0.8),
              let thumb = resized(image, maxSide: 240).jpegData(compressionQuality: 0.7) else { return nil }
        return (full, thumb)
    }

    private static func resized(_ image: UIImage, maxSide: CGFloat) -> UIImage {
        let size = image.size
        let longest = max(size.width, size.height)
        guard longest > maxSide, longest > 0 else { return image }
        let scale = maxSide / longest
        let target = CGSize(width: size.width * scale, height: size.height * scale)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        return UIGraphicsImageRenderer(size: target, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
    }
}
