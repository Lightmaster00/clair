import AppKit
import SwiftUI

/// State of every screen, kept while the window is open.
@MainActor
final class ClairModel: ObservableObject {
    // Cleanup
    @Published var junk: [JunkResult] = []
    @Published var selectedJunk = Set<String>()
    @Published var scanningJunk = false
    @Published var lastFreed: Int64?

    // Large files
    @Published var bigFiles: [BigFile] = []
    @Published var selectedBig = Set<String>()
    @Published var scanningBig = false
    @Published var minBigSize: Int64 = 100 * 1_048_576

    // Apps
    @Published var apps: [InstalledApp] = []
    @Published var appSizes: [String: Int64] = [:]
    @Published var orphans: [(bundleID: String, urls: [URL])] = []
    @Published var loadingApps = false
    @Published var updates: [AppUpdate] = []
    @Published var checkingUpdates = false

    // Optimization
    @Published var launchItems: [LaunchItem] = []
    @Published var heavy: (cpu: [HeavyProcess], memory: [HeavyProcess]) = ([], [])

    @Published var busy: String?
    private let prefs = Prefs.shared

    var selectedJunkTotal: Int64 { junk.flatMap(\.items).filter { selectedJunk.contains($0.id) }.reduce(0) { $0 + $1.size } }

    // MARK: Cleanup

    func scanJunk() async {
        scanningJunk = true
        lastFreed = nil
        let results = await Task.detached(priority: .userInitiated) { JunkScanner.scan() }.value
        junk = results
        selectedJunk = Set(results.filter { $0.category.selectedByDefault }.flatMap { $0.items.map(\.id) })
        scanningJunk = false
    }

    func cleanJunk() async {
        let items = junk.flatMap(\.items).filter { selectedJunk.contains($0.id) }
        guard !items.isEmpty else { return }
        if items.contains(where: { $0.categoryID == "trash" }) {
            guard confirm(S.emptyTrashConfirm, S.emptyTrashConfirmDetail, button: S.jTrashEmpty) else { return }
        }
        busy = S.cleaning
        let direct = prefs.deleteCachesDirectly
        let result = await Task.detached(priority: .userInitiated) { JunkScanner.clean(items, deleteCachesDirectly: direct) }.value
        busy = nil
        lastFreed = result.freed
        if !result.failed.isEmpty { NSLog("Clair: \(result.failed.count) items could not be cleaned") }
        await scanJunk()
        lastFreed = result.freed
    }

    // MARK: Large files

    func scanBig() async {
        scanningBig = true
        let min = minBigSize
        bigFiles = await Task.detached(priority: .userInitiated) { BigFileScanner.scan(minSize: min) }.value
        selectedBig = []
        scanningBig = false
    }

    func trashBig() {
        let files = bigFiles.filter { selectedBig.contains($0.id) }
        guard !files.isEmpty, confirm(S.trashFilesConfirm(files.count), Bytes.format(files.reduce(0) { $0 + $1.size }), button: S.moveToTrash) else { return }
        NSWorkspace.shared.recycle(files.map(\.url)) { [weak self] done, _ in
            DispatchQueue.main.async {
                self?.bigFiles.removeAll { done[$0.url] != nil }
                self?.selectedBig = []
            }
        }
    }

    // MARK: Apps

    func loadApps() async {
        loadingApps = true
        let list = await Task.detached(priority: .userInitiated) { AppCatalog.installed() }.value
        apps = list
        let ids = Set(list.map(\.bundleID))
        orphans = await Task.detached(priority: .utility) { Leftovers.orphans(installed: ids) }.value
        loadingApps = false
        for app in list where appSizes[app.id] == nil {
            let url = app.url
            let size = await Task.detached(priority: .utility) { DiskSize.of(url) }.value
            appSizes[app.id] = size
        }
    }

    func uninstall(_ app: InstalledApp) {
        let leftovers = Leftovers.find(bundleID: app.bundleID, name: app.name,
                                       otherInstalledIDs: apps.map(\.bundleID))
        let detail = S.uninstallDetail(leftovers.count) + (leftovers.isEmpty ? "" : "\n\n" + leftovers.prefix(8).map { "• " + $0.path.replacingOccurrences(of: NSHomeDirectory(), with: "~") }.joined(separator: "\n"))
        guard confirm(S.uninstallConfirm(app.name), detail, button: S.uninstall) else { return }
        for running in NSRunningApplication.runningApplications(withBundleIdentifier: app.bundleID) { running.terminate() }
        NSWorkspace.shared.recycle([app.url] + leftovers) { [weak self] done, error in
            DispatchQueue.main.async {
                if done[app.url] != nil {
                    self?.apps.removeAll { $0.id == app.id }
                } else if let error {
                    showError(S.uninstallFailed, error)
                }
            }
        }
    }

    func removeOrphan(_ bundleID: String) {
        guard let entry = orphans.first(where: { $0.bundleID == bundleID }) else { return }
        NSWorkspace.shared.recycle(entry.urls) { [weak self] _, _ in
            DispatchQueue.main.async { self?.orphans.removeAll { $0.bundleID == bundleID } }
        }
    }

    func checkUpdates() async {
        if apps.isEmpty { await loadApps() }
        checkingUpdates = true
        var found: [AppUpdate] = []
        await withTaskGroup(of: AppUpdate?.self) { group in
            for app in apps where app.feedURL != nil || app.fromAppStore {
                group.addTask { await UpdateChecker.check(app) }
            }
            for await update in group { if let update { found.append(update) } }
        }
        updates = found.sorted { $0.app.name < $1.app.name }
        checkingUpdates = false
    }

    // MARK: Optimization

    func loadOptimization() async {
        launchItems = await Task.detached { LaunchItems.all() }.value
        heavy = await Task.detached { HeavyProcess.top() }.value
    }

    func toggle(_ item: LaunchItem) async {
        let enable = item.disabled
        await Task.detached { LaunchItems.setEnabled(item, enable) }.value
        launchItems = await Task.detached { LaunchItems.all() }.value
    }

    // MARK: Helpers

    func confirm(_ title: String, _ detail: String, button: String) -> Bool {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = detail
        alert.addButton(withTitle: button)
        alert.addButton(withTitle: S.cancel)
        return alert.runModal() == .alertFirstButtonReturn
    }
}
