import AppKit
import UserNotifications

/// A weekly cleanup of caches and logs only (never the Trash, Mail attachments or iPhone backups),
/// run by Clair while it is open, followed by a notification of what was freed.
enum CleanupSchedule {
    /// What the weekly cleanup may take: the categories selected by default that are caches.
    static var categories: [JunkCategory] { JunkCategory.all.filter { $0.isCache && $0.selectedByDefault } }

    /// The last moment the cleanup should have run: this week's chosen day and hour, or last week's.
    static func lastSlot(before now: Date, weekday: Int, hour: Int, calendar: Calendar = .current) -> Date? {
        // Searching back from just after now counts a slot that is exactly now.
        var c = DateComponents()
        c.weekday = weekday
        c.hour = hour
        c.minute = 0
        return calendar.nextDate(after: now.addingTimeInterval(1), matching: c, matchingPolicy: .nextTime, direction: .backward)
    }

    /// Due when the latest slot has passed and the cleanup hasn't run since (a Mac asleep at that moment catches up).
    static func isDue(lastRun: Date?, now: Date, weekday: Int, hour: Int, calendar: Calendar = .current) -> Bool {
        guard let slot = lastSlot(before: now, weekday: weekday, hour: hour, calendar: calendar) else { return false }
        guard let lastRun else { return true }
        return lastRun < slot
    }
}

@MainActor
final class AutoCleaner {
    static let shared = AutoCleaner()
    private var timer: Timer?
    private var running = false

    func start() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 15 * 60, repeats: true) { _ in
            MainActor.assumeIsolated { AutoCleaner.shared.check() }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 60) { self.check() }
    }

    func check() {
        let prefs = Prefs.shared
        guard prefs.weeklyCleanup, !running,
              CleanupSchedule.isDue(lastRun: prefs.lastAutoClean, now: Date(), weekday: prefs.cleanupWeekday, hour: prefs.cleanupHour) else { return }
        running = true
        let direct = prefs.deleteCachesDirectly
        Task {
            let freed = await Task.detached(priority: .utility) { () -> Int64 in
                let items = JunkScanner.scan(categories: CleanupSchedule.categories).flatMap(\.items)
                return JunkScanner.clean(items, deleteCachesDirectly: direct).freed
            }.value
            prefs.lastAutoClean = Date()
            running = false
            Self.notify(freed: freed)
        }
    }

    static func requestPermission() {
        guard Bundle.main.bundleURL.pathExtension == "app" else { return }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert]) { _, _ in }
    }

    private static func notify(freed: Int64) {
        guard Bundle.main.bundleURL.pathExtension == "app", freed > 0 else { return }
        let content = UNMutableNotificationContent()
        content.title = S.autoCleanDone
        content.body = S.autoCleanFreed(Bytes.format(freed))
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "weekly-clean", content: content, trigger: nil))
    }
}
