import SwiftUI
import SwiftData
import LocalAuthentication

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @AppStorage(SettingsKeys.autoDeleteDays, store: AppGroup.defaults) private var autoDeleteDays = 0
    @AppStorage(SettingsKeys.lockEnabled, store: AppGroup.defaults) private var lockEnabled = false

    @State private var showOnboarding = false
    @State private var showClearDialog = false
    @State private var itemCount = 0

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Auto-delete", selection: $autoDeleteDays) {
                        ForEach(AutoDelete.allCases) { Text($0.title).tag($0.rawValue) }
                    }
                    .onChange(of: autoDeleteDays) { _, _ in
                        try? ClipStore.prune(context)
                        try? context.save()
                        refreshCount()
                    }
                    LabeledContent("Stored", value: "\(itemCount)")
                } header: {
                    Text("History")
                } footer: {
                    Text("Default is Never: nothing is deleted unless you delete it. No history limit. Pinned items are never auto-deleted.")
                }

                Section {
                    Toggle(isOn: lockBinding) {
                        Label("Require Face ID", systemImage: "faceid")
                    }
                } header: {
                    Text("Privacy")
                } footer: {
                    Text("Locks the app (falls back to your passcode). Items copied from password managers are skipped automatically. Everything stays on this iPhone — ClipVault has no network code.")
                }

                Section("Setup") {
                    Button { showOnboarding = true } label: {
                        Label("Back Tap & keyboard setup", systemImage: "hand.tap")
                    }
                    NavigationLink {
                        FullAccessView()
                    } label: {
                        Label("Why the keyboard needs Full Access", systemImage: "keyboard")
                    }
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                    } label: {
                        Label("Open ClipVault in Settings", systemImage: "gear")
                    }
                }

                Section {
                    Button("Clear All…", role: .destructive) { showClearDialog = true }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .confirmationDialog("Clear clipboard history?", isPresented: $showClearDialog, titleVisibility: .visible) {
                Button("Clear All (keep pinned)", role: .destructive) { clear(keepPinned: true) }
                Button("Clear Everything", role: .destructive) { clear(keepPinned: false) }
            }
            .sheet(isPresented: $showOnboarding) { OnboardingView() }
            .onAppear(perform: refreshCount)
        }
    }

    /// Turning the lock on requires a successful authentication first.
    private var lockBinding: Binding<Bool> {
        Binding(
            get: { lockEnabled },
            set: { newValue in
                guard newValue else { lockEnabled = false; return }
                let la = LAContext()
                var error: NSError?
                guard la.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else { return }
                la.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Turn on the ClipVault lock") { ok, _ in
                    DispatchQueue.main.async { if ok { lockEnabled = true } }
                }
            }
        )
    }

    private func refreshCount() {
        itemCount = (try? context.fetchCount(FetchDescriptor<ClipItem>())) ?? 0
    }

    private func clear(keepPinned: Bool) {
        try? ClipStore.clearAll(keepPinned: keepPinned, in: context)
        refreshCount()
    }
}
