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

    private init() {
        let d = UserDefaults.standard
        deleteCachesDirectly = d.object(forKey: "deleteCachesDirectly") as? Bool ?? false
        autoCheckUpdates = d.object(forKey: "autoCheckUpdates") as? Bool ?? true
    }
}
