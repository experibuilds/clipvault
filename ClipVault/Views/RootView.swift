import SwiftUI
import SwiftData
import LocalAuthentication

/// Hosts the history, the optional Face ID lock and first-run onboarding.
struct RootView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.modelContext) private var context

    @AppStorage(SettingsKeys.lockEnabled, store: AppGroup.defaults) private var lockEnabled = false
    @AppStorage(SettingsKeys.onboardingDone, store: AppGroup.defaults) private var onboardingDone = false

    @State private var isUnlocked = false
    @State private var needsAuth = true
    @State private var isAuthenticating = false
    @State private var refreshID = UUID()

    private var showLock: Bool { lockEnabled && (!isUnlocked || scenePhase != .active) }

    var body: some View {
        ZStack {
            HistoryView()
                .id(refreshID) // re-query so items saved by the keyboard/share/intent show up
            if showLock {
                LockView(isAuthenticating: isAuthenticating, unlock: authenticate)
                    .transition(.opacity)
            }
        }
        .sheet(isPresented: onboardingBinding) {
            OnboardingView()
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                try? ClipStore.prune(context)
                try? context.save()
                refreshID = UUID()
                if lockEnabled && needsAuth {
                    needsAuth = false
                    authenticate()
                }
            case .background:
                isUnlocked = false
                needsAuth = true
            default:
                break
            }
        }
        .task {
            if lockEnabled && needsAuth {
                needsAuth = false
                authenticate()
            }
        }
    }

    private var onboardingBinding: Binding<Bool> {
        Binding(
            get: { !onboardingDone && !showLock },
            set: { if !$0 { onboardingDone = true } }
        )
    }

    private func authenticate() {
        guard !isAuthenticating else { return }
        let la = LAContext()
        var error: NSError?
        // Face ID / Touch ID with passcode fallback.
        guard la.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            isUnlocked = true // no passcode set on device: nothing to lock with
            return
        }
        isAuthenticating = true
        la.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Unlock your clipboard history") { success, _ in
            DispatchQueue.main.async {
                isAuthenticating = false
                if success { withAnimation { isUnlocked = true } }
            }
        }
    }
}

struct LockView: View {
    let isAuthenticating: Bool
    let unlock: () -> Void

    var body: some View {
        ZStack {
            Rectangle().fill(.ultraThickMaterial).ignoresSafeArea()
            VStack(spacing: 16) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(.tint)
                Text("ClipVault is locked")
                    .font(.title3.bold())
                Button("Unlock", action: unlock)
                    .buttonStyle(.borderedProminent)
                    .disabled(isAuthenticating)
            }
        }
    }
}
