import Foundation

enum PrefKey {
    static let skippedVersion = "skippedVersion"
}

@MainActor
final class Prefs: ObservableObject {
    static let shared = Prefs()
    private let d = UserDefaults.standard

    /// Caches and logs are deleted instead of going to the Trash.
    @Published var deleteCachesDirectly: Bool { didSet { d.set(deleteCachesDirectly, forKey: "deleteCachesDirectly") } }
    @Published var autoCheckUpdates: Bool { didSet { d.set(autoCheckUpdates, forKey: "autoCheckUpdates") } }
    /// Caches and logs cleaned once a week by themselves.
    @Published var weeklyCleanup: Bool { didSet { d.set(weeklyCleanup, forKey: "weeklyCleanup") } }
    /// 1 = Sunday … 7 = Saturday, as Calendar counts.
    @Published var cleanupWeekday: Int { didSet { d.set(cleanupWeekday, forKey: "cleanupWeekday") } }
    @Published var cleanupHour: Int { didSet { d.set(cleanupHour, forKey: "cleanupHour") } }
    @Published var lastAutoClean: Date? { didSet { d.set(lastAutoClean, forKey: "lastAutoClean") } }

    private init() {
        let d = UserDefaults.standard
        deleteCachesDirectly = d.object(forKey: "deleteCachesDirectly") as? Bool ?? false
        autoCheckUpdates = d.object(forKey: "autoCheckUpdates") as? Bool ?? true
        weeklyCleanup = d.object(forKey: "weeklyCleanup") as? Bool ?? false
        cleanupWeekday = d.object(forKey: "cleanupWeekday") as? Int ?? 2
        cleanupHour = d.object(forKey: "cleanupHour") as? Int ?? 12
        lastAutoClean = d.object(forKey: "lastAutoClean") as? Date
    }
}
