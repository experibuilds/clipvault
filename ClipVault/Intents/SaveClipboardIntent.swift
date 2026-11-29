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

    static var parameterSummary: some ParameterSummary {
        Summary("Save \(\.$text) to ClipVault")
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        if PasteboardGuard.clipboardIsConcealed {
            return .result()
        }

        let pb = UIPasteboard.general
        let context = try ClipStore.newContext()

        // Images: Shortcuts can't pass an image into a text field, so read it straight
        // from the clipboard. hasImages only checks the type, no paste prompt.
        if pb.hasImages {
            guard let image = pb.image, let encoded = ItemLoader.encode(image) else {
                throw ClipVaultIntentError.cannotReadImage
            }
            try ClipStore.save(.image(full: encoded.full, thumbnail: encoded.thumb), source: "Shortcut", in: context)
            return .result()
        }

        var value = text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if value.isEmpty {
            value = pb.url?.absoluteString ?? pb.string ?? ""
            value = value.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        guard !value.isEmpty else {
            return .result()
        }

        try ClipStore.save(.text(value), source: "Shortcut", in: context)
        return .result()
    }
}

enum ClipVaultIntentError: Error, CustomLocalizedStringResourceConvertible {
    case cannotReadImage

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .cannotReadImage:
            return "ClipVault couldn't read the image. Allow it in Settings › Apps › ClipVault › Paste from Other Apps."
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
