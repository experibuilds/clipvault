import UIKit
import SwiftUI
import Observation

/// Share extension: saves shared text, links and images to ClipVault, then closes itself.
final class ShareViewController: UIViewController {
    private let model = ShareModel()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear

        let host = UIHostingController(rootView: ShareView(model: model) { [weak self] in self?.finish() })
        host.view.backgroundColor = .clear
        host.view.translatesAutoresizingMaskIntoConstraints = false
        addChild(host)
        view.addSubview(host.view)
        NSLayoutConstraint.activate([
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            host.view.topAnchor.constraint(equalTo: view.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        host.didMove(toParent: self)

        let providers = (extensionContext?.inputItems as? [NSExtensionItem] ?? [])
            .flatMap { $0.attachments ?? [] }

        Task { @MainActor in
            await save(providers)
        }
    }

    @MainActor
    private func save(_ providers: [NSItemProvider]) async {
        let clips = await ItemLoader.load(providers)
        guard !clips.isEmpty else {
            model.state = .failed("Nothing ClipVault can save here.")
            return
        }
        do {
            let context = try ClipStore.newContext()
            for clip in clips { try ClipStore.save(clip, source: "Share", in: context) }
            model.state = .saved(clips.count)
            try? await Task.sleep(for: .seconds(0.9))
            finish()
        } catch {
            model.state = .failed(error.localizedDescription)
        }
    }

    private func finish() {
        extensionContext?.completeRequest(returningItems: nil, completionHandler: nil)
    }
}

@MainActor
@Observable
final class ShareModel {
    enum State: Equatable {
        case saving
        case saved(Int)
        case failed(String)
    }
    var state: State = .saving
}

struct ShareView: View {
    let model: ShareModel
    let done: () -> Void

    var body: some View {
        VStack {
            Spacer()
            VStack(spacing: 14) {
                switch model.state {
                case .saving:
                    ProgressView()
                    Text("Saving to ClipVault…").font(.headline)
                case .saved(let count):
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 44))
                        .foregroundStyle(.green)
                    Text(count == 1 ? "Saved to ClipVault" : "Saved \(count) items").font(.headline)
                case .failed(let message):
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 40))
                        .foregroundStyle(.orange)
                    Text("Couldn't save").font(.headline)
                    Text(message).font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    Button("Close", action: done).buttonStyle(.borderedProminent)
                }
            }
            .padding(28)
            .frame(maxWidth: 320)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22))
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .animation(.easeInOut, value: model.state)
    }
}
