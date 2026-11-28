import SwiftUI
import UIKit

struct KeyboardView: View {
    @Bindable var model: KeyboardModel
    /// Needed for the system globe key (tap = next keyboard, hold = keyboard list).
    weak var controller: UIInputViewController?

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider().opacity(0.4)
            content
                .frame(maxHeight: .infinity)
            bottomBar
        }
        .overlay(alignment: .top) {
            if let toast = model.toast {
                Text(toast)
                    .font(.footnote.weight(.semibold))
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(.regularMaterial, in: Capsule())
                    .padding(.top, 40)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: model.toast)
    }

    // MARK: Header

    private var header: some View {
        HStack {
            Label("ClipVault", systemImage: "doc.on.clipboard")
                .font(.subheadline.weight(.semibold))
            Spacer()
            if model.hasFullAccess {
                Button { model.saveClipboard() } label: {
                    Label("Save", systemImage: "plus.circle.fill")
                        .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .controlSize(.small)
                Picker("Filter", selection: $model.showPinnedOnly) {
                    Text("Recent").tag(false)
                    Text("Pinned").tag(true)
                }
                .pickerStyle(.segmented)
                .frame(width: 140)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
    }

    // MARK: Content

    @ViewBuilder private var content: some View {
        if !model.hasFullAccess {
            fullAccessNeeded
        } else if let error = model.loadError {
            message("Couldn't open your clips", detail: error)
        } else if model.visibleClips.isEmpty {
            message(model.showPinnedOnly ? "No pinned clips" : "No clips yet",
                    detail: model.showPinnedOnly ? "Pin items in the ClipVault app." : "Copy something, then tap Save above (or use Back Tap / Share).")
        } else {
            ScrollView {
                LazyVStack(spacing: 6) {
                    ForEach(model.visibleClips) { clip in
                        Button { model.use(clip) } label: { ClipCell(clip: clip) }
                            .buttonStyle(KeyButtonStyle())
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
            }
        }
    }

    private var fullAccessNeeded: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Turn on Full Access", systemImage: "lock.open")
                .font(.headline)
            Text("Settings → General → Keyboard → Keyboards → ClipVault → Allow Full Access.")
                .font(.footnote)
            Text("It's only used to read your saved clips from on-device storage. ClipVault has no network code and never reads what you type.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(16)
    }

    private func message(_ title: String, detail: String) -> some View {
        VStack(spacing: 6) {
            Text(title).font(.headline)
            Text(detail).font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(16)
    }

    // MARK: Bottom bar

    private var bottomBar: some View {
        HStack(spacing: 6) {
            if model.needsGlobe, let controller {
                GlobeKey(controller: controller)
                    .frame(width: 44, height: 40)
            }
            Button { model.insertText(" ") } label: {
                Text("space").frame(maxWidth: .infinity)
            }
            .buttonStyle(KeyButtonStyle(height: 40))

            RepeatingKey(systemImage: "delete.left") { model.deleteBackward() }
                .frame(width: 52, height: 40)

            Button { model.insertText("\n") } label: {
                Image(systemName: "return").frame(width: 40)
            }
            .buttonStyle(KeyButtonStyle(height: 40))
            .frame(width: 60)
        }
        .padding(.horizontal, 6)
        .padding(.bottom, 4)
        .padding(.top, 2)
    }
}

// MARK: - Pieces

private struct ClipCell: View {
    let clip: KeyboardClip

    var body: some View {
        HStack(spacing: 10) {
            if clip.kind == .image, let data = clip.thumbnail, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable().scaledToFill()
                    .frame(width: 40, height: 40)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                Text("Image — tap to copy").font(.subheadline)
            } else {
                Image(systemName: clip.kind == .link ? "link" : "text.alignleft")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(width: 18)
                Text(clip.text)
                    .font(.subheadline)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            Spacer(minLength: 0)
            if clip.isPinned {
                Image(systemName: "pin.fill").font(.caption2).foregroundStyle(.orange)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct KeyButtonStyle: ButtonStyle {
    var height: CGFloat? = nil

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(.primary)
            .padding(.horizontal, 10)
            .padding(.vertical, height == nil ? 9 : 0)
            .frame(height: height)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(uiColor: .secondarySystemBackground).opacity(configuration.isPressed ? 0.5 : 1))
                    .shadow(color: .black.opacity(0.15), radius: 0, y: 1)
            )
            .contentShape(Rectangle())
    }
}

/// Delete key that repeats while held.
private struct RepeatingKey: View {
    let systemImage: String
    let action: () -> Void
    @State private var timer: Timer?

    var body: some View {
        Image(systemName: systemImage)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(RoundedRectangle(cornerRadius: 8).fill(Color(uiColor: .tertiarySystemFill)))
            .contentShape(Rectangle())
            .onLongPressGesture(minimumDuration: 0.4, maximumDistance: 30) {
                // long press reached → start repeating
                timer?.invalidate()
                timer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { _ in action() }
            } onPressingChanged: { pressing in
                if pressing {
                    action()
                } else {
                    timer?.invalidate()
                    timer = nil
                }
            }
            .accessibilityLabel("Delete")
            .accessibilityAddTraits(.isButton)
    }
}

/// The system "next keyboard" key, wired to handleInputModeList so long-press shows the picker.
private struct GlobeKey: UIViewRepresentable {
    let controller: UIInputViewController

    func makeUIView(context: Context) -> UIButton {
        var config = UIButton.Configuration.plain()
        config.image = UIImage(systemName: "globe")
        config.baseForegroundColor = .label
        let button = UIButton(configuration: config)
        button.backgroundColor = .tertiarySystemFill
        button.layer.cornerRadius = 8
        button.addTarget(controller, action: #selector(UIInputViewController.handleInputModeList(from:with:)), for: .allTouchEvents)
        button.accessibilityLabel = "Next keyboard"
        return button
    }

    func updateUIView(_ uiView: UIButton, context: Context) {}
}
