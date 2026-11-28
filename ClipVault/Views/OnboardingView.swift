import SwiftUI

struct OnboardingView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var page = 0

    var body: some View {
        NavigationStack {
            TabView(selection: $page) {
                welcome.tag(0)
                backTap.tag(1)
                keyboard.tag(2)
                FullAccessView(compact: true).tag(3)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .always))
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(page == 3 ? "Done" : "Skip") { dismiss() }
                }
                ToolbarItem(placement: .bottomBar) {
                    if page < 3 {
                        Button("Next") { withAnimation { page += 1 } }
                            .buttonStyle(.borderedProminent)
                    }
                }
            }
        }
    }

    // MARK: Pages

    private var welcome: some View {
        pageLayout(icon: "doc.on.clipboard.fill", title: "Welcome to ClipVault") {
            Step(n: 1, text: "Copy something in any app.")
            Step(n: 2, text: "Double-tap the back of your iPhone (Back Tap) — it's saved silently.")
            Step(n: 3, text: "Later, switch to the ClipVault keyboard (🌐) and tap any saved item to paste it.")
            Text("You can also save from the Share sheet, or tap Paste inside the app. Everything stays on this iPhone.")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }

    private var backTap: some View {
        pageLayout(icon: "hand.tap.fill", title: "Set up Back Tap") {
            Text("1 · Create the shortcut").font(.headline)
            Step(n: 1, text: "Open **Shortcuts** → tap **+**.")
            Step(n: 2, text: "Add action **Get Clipboard**.")
            Step(n: 3, text: "Add action **Save Clipboard** (ClipVault). Its Text should show **Clipboard** — if not, tap Text and pick Clipboard.")
            Step(n: 4, text: "Rename the shortcut **Save to ClipVault**.")
            Text("2 · Attach it to Back Tap").font(.headline).padding(.top, 6)
            Step(n: 5, text: "**Settings → Accessibility → Touch → Back Tap → Double Tap** → choose **Save to ClipVault**.")
            Text("3 · Stop the paste prompt").font(.headline).padding(.top, 6)
            Step(n: 6, text: "**Settings → Apps → Shortcuts → Paste from Other Apps → Allow**.")
            Button {
                if let url = URL(string: "shortcuts://") { UIApplication.shared.open(url) }
            } label: {
                Label("Open Shortcuts", systemImage: "square.2.layers.3d")
            }
            .buttonStyle(.bordered)
            .padding(.top, 4)
        }
    }

    private var keyboard: some View {
        pageLayout(icon: "keyboard.fill", title: "Add the keyboard") {
            Step(n: 1, text: "**Settings → General → Keyboard → Keyboards → Add New Keyboard…** → **ClipVault**.")
            Step(n: 2, text: "Tap **ClipVault** in that list → turn on **Allow Full Access**.")
            Step(n: 3, text: "In any text field, hold or tap 🌐 and pick **ClipVault**. Tap a clip to insert it.")
            Button {
                if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
            } label: {
                Label("Open ClipVault Settings", systemImage: "gear")
            }
            .buttonStyle(.bordered)
            Text("Shortcut: the ClipVault page in Settings also has a **Keyboards** entry with both toggles.")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }

    private func pageLayout<Content: View>(icon: String, title: String, @ViewBuilder content: () -> Content) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 48))
                    .foregroundStyle(.tint)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 12)
                Text(title).font(.title.bold()).frame(maxWidth: .infinity)
                content()
            }
            .padding(24)
            .padding(.bottom, 48)
        }
    }
}

struct Step: View {
    let n: Int
    let text: LocalizedStringKey

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text("\(n)")
                .font(.caption.bold())
                .frame(width: 22, height: 22)
                .background(Circle().fill(.tint.opacity(0.15)))
            Text(text)
        }
    }
}
