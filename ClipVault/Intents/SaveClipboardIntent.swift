import AppIntents
import SwiftData
import UIKit

/// "Save Clipboard" — runs in the background (never opens the app).
/// Recommended Shortcut for Back Tap:  Get Clipboard  →  Save Clipboard (Text = Clipboard)
struct SaveClipboardIntent: AppIntent {
    static let title: LocalizedStringResource = "Save Clipboard"
    static let description = IntentDescription(
        "Saves text to ClipVault without opening the app. Put “Get Clipboard” before it, then assign the shortcut to Back Tap.",
        categoryName: "Clipboard"
    )
    static let openAppWhenRun: Bool = false

    @Parameter(
        title: "Text",
        description: "What to save. Leave empty to read the clipboard directly (iOS may ask for paste permission).",
        inputConnectionBehavior: .connectToPreviousIntentResult
    )
    var text: String?

    @Parameter(
        title: "Image",
        description: "Set this to Clipboard too, so copied images are saved as pictures (not their file names).",
        supportedTypeIdentifiers: ["public.image"]
    )
    var image: IntentFile?

    static var parameterSummary: some ParameterSummary {
        Summary("Save \(\.$text) to ClipVault") {
            \.$image
        }
    }

    /// Shortcuts fills the Text field with an image's file name when the clipboard holds an image.
    private static func looksLikeImageName(_ s: String) -> Bool {
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        guard t.isEmpty == false else { return true }
        if t.range(of: #"^[^\n/]{1,200}\.(png|jpe?g|heic|heif|gif|webp|tiff?|bmp)$"#,
                   options: [.regularExpression, .caseInsensitive]) != nil { return true }
        // Photos names without extension, e.g. "IMG_4532", "Screenshot 2026-11-29 at 17.40"
        return t.range(of: #"^(IMG|IMAGE|PHOTO|PXL|DSC|SCREENSHOT|WHATSAPP IMAGE)[ _-][^\n/]{0,80}$"#,
                       options: [.regularExpression, .caseInsensitive]) != nil
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        if PasteboardGuard.clipboardIsConcealed {
            return .result()
        }

        let pb = UIPasteboard.general
        let context = try ClipStore.newContext()

        // Image handed over by Shortcuts (Image = Clipboard)
        if let file = image,
           let picture = UIImage(data: file.data), let encoded = ItemLoader.encode(picture) {
            try ClipStore.save(.image(full: encoded.full, thumbnail: encoded.thumb), source: "Shortcut", in: context)
            return .result()
        }

        // Images: Shortcuts turns a copied image into its file name when it fills the
        // Text field, so check the clipboard for an image first and save that instead.
        if ClipboardReader.mayContainImage {
            if let clip = await ClipboardReader.readImage() {
                try ClipStore.save(clip, source: "Shortcut", in: context)
                return .result()
            }
            if pb.hasImages { throw ClipVaultIntentError.cannotReadImage }
        }

        var value = text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if value.isEmpty {
            value = pb.url?.absoluteString ?? pb.string ?? ""
            value = value.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        guard !value.isEmpty else {
            return .result()
        }

        // A bare image file name means an image was copied but couldn't be received.
        if image == nil, Self.looksLikeImageName(value) {
            throw ClipVaultIntentError.imageFieldNotSet
        }

        try ClipStore.save(.text(value), source: "Shortcut", in: context)
        return .result()
    }
}

enum ClipVaultIntentError: Error, CustomLocalizedStringResourceConvertible {
    case cannotReadImage
    case imageFieldNotSet

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .cannotReadImage:
            return "ClipVault couldn't read the image. Allow it in Settings › Apps › ClipVault › Paste from Other Apps."
        case .imageFieldNotSet:
            return "To save images: open this shortcut, tap the arrow on “Save … to ClipVault” and set Image to Clipboard."
        }
    }
}

struct ClipVaultShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: SaveClipboardIntent(),
            phrases: [
                "Save to \(.applicationName)",
                "Save clipboard to \(.applicationName)",
            ],
            shortTitle: "Save Clipboard",
            systemImageName: "doc.on.clipboard"
        )
    }
}
