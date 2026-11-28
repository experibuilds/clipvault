import Foundation

/// Single source of truth for the shared App Group.
/// If you change it, also change the three files in Config/*.entitlements.
enum AppGroup {
    static let id = "group.com.experibuilds.clipvault"

    static var defaults: UserDefaults {
        UserDefaults(suiteName: id) ?? .standard
    }
}

enum SettingsKeys {
    static let autoDeleteDays = "autoDeleteDays"      // 0 = never
    static let lockEnabled = "lockEnabled"
    static let onboardingDone = "onboardingDone"
    static let lastCapturedChangeCount = "lastCapturedChangeCount"
}

enum AutoDelete: Int, CaseIterable, Identifiable {
    case never = 0
    case oneDay = 1
    case sevenDays = 7
    case thirtyDays = 30

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .never: return "Never"
        case .oneDay: return "After 1 day"
        case .sevenDays: return "After 7 days"
        case .thirtyDays: return "After 30 days"
        }
    }
}
