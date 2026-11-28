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

        var value = text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if value.isEmpty {
            let pb = UIPasteboard.general
            value = pb.url?.absoluteString ?? pb.string ?? ""
            value = value.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        guard !value.isEmpty else {
            return .result()
        }

        let context = try ClipStore.newContext()
        try ClipStore.save(.text(value), source: "Shortcut", in: context)
        return .result()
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
