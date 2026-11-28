import SwiftUI

/// Plain-language explanation of why the keyboard asks for Full Access.
struct FullAccessView: View {
    var compact = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(.tint)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 12)
                Text("About Full Access")
                    .font(.title.bold())
                    .frame(maxWidth: .infinity)

                Text("iOS shows a scary warning for every keyboard that asks for Full Access. Here's exactly what ClipVault does with it.")

                point("tray.full", "Why it's needed",
                      "Your saved clips live in storage shared between the app and its keyboard. iOS only lets a keyboard read that shared storage when Full Access is on. Without it, the keyboard can't see your clips.")
                point("photo", "Images",
                      "Keyboards can only type text. To paste an image, the keyboard copies it to your clipboard so you can paste it — that also needs Full Access.")
                point("wifi.slash", "No network, ever",
                      "ClipVault contains no networking code. Nothing you type or save leaves your iPhone — no servers, no analytics, no iCloud sync.")
                point("keyboard.badge.eye", "No keystroke logging",
                      "The ClipVault keyboard has no letter keys and never reads what you type. It only inserts the clip you tap.")
                point("eye.slash", "Passwords skipped",
                      "Items that password managers mark as private are never saved.")

                Text("Turn it on: **Settings → General → Keyboard → Keyboards → ClipVault → Allow Full Access**.")
                    .padding(.top, 4)
            }
            .padding(24)
            .padding(.bottom, compact ? 48 : 0)
        }
        .navigationTitle(compact ? "" : "Full Access")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func point(_ icon: String, _ title: String, _ body: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(.tint)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(body).foregroundStyle(.secondary)
            }
        }
    }
}
