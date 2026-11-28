import SwiftUI
import SwiftData

@main
struct ClipVaultApp: App {
    private let container: ModelContainer?
    private let loadError: String?

    init() {
        do {
            container = try ClipStore.container()
            loadError = nil
        } catch {
            container = nil
            loadError = error.localizedDescription
        }
    }

    var body: some Scene {
        WindowGroup {
            if let container {
                RootView()
                    .modelContainer(container)
            } else {
                ContentUnavailableView(
                    "Storage unavailable",
                    systemImage: "exclamationmark.triangle",
                    description: Text("ClipVault couldn't open its App Group storage. Check that every target has the App Group “\(AppGroup.id)” enabled.\n\n\(loadError ?? "")")
                )
            }
        }
    }
}
