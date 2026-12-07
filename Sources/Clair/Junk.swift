import Foundation

/// A kind of junk Clair knows how to clean.
struct JunkCategory: Identifiable, Hashable {
    let id: String
    let title: String
    let detail: String
    let symbol: String
    /// Folders whose direct children are the items to clean (relative to home).
    let roots: [String]
    /// Selected by default in a scan.
    let selectedByDefault: Bool
    /// Caches can be deleted directly (when allowed in Settings); everything else goes to the Trash.
    let isCache: Bool
    /// Emptying the Trash is always a real deletion.
    var isTrash: Bool { id == "trash" }

    static var all: [JunkCategory] {
        [
            JunkCategory(id: "caches", title: S.jUserCaches, detail: S.jUserCachesDetail, symbol: "archivebox",
                         roots: ["Library/Caches"], selectedByDefault: true, isCache: true),
            JunkCategory(id: "logs", title: S.jLogs, detail: S.jLogsDetail, symbol: "doc.text",
                         roots: ["Library/Logs"], selectedByDefault: true, isCache: true),
            JunkCategory(id: "dev", title: S.jDev, detail: S.jDevDetail, symbol: "hammer",
                         roots: ["Library/Developer/Xcode/DerivedData", "Library/Developer/Xcode/iOS DeviceSupport",
                                 "Library/Developer/Xcode/watchOS DeviceSupport", "Library/Developer/CoreSimulator/Caches",
                                 ".npm/_cacache", ".gradle/caches", ".cargo/registry/cache", "go/pkg/mod/cache",
                                 ".cocoapods/repos", ".cache"],
                         selectedByDefault: true, isCache: true),
            JunkCategory(id: "state", title: S.jSavedState, detail: S.jSavedStateDetail, symbol: "macwindow",
                         roots: ["Library/Saved Application State"], selectedByDefault: false, isCache: true),
            JunkCategory(id: "mail", title: S.jMail, detail: S.jMailDetail, symbol: "paperclip",
                         roots: ["Library/Containers/com.apple.mail/Data/Library/Mail Downloads"], selectedByDefault: true, isCache: false),
            JunkCategory(id: "backups", title: S.jBackups, detail: S.jBackupsDetail, symbol: "iphone",
                         roots: ["Library/Application Support/MobileSync/Backup"], selectedByDefault: false, isCache: false),
            JunkCategory(id: "trash", title: S.jTrash, detail: S.jTrashDetail, symbol: "trash",
                         roots: [".Trash"], selectedByDefault: false, isCache: false),
        ]
    }

    /// Items Clair never touches, even inside a junk folder.
    static func isProtected(_ name: String, category: String) -> Bool {
        if name.hasPrefix(".") && category != "trash" { return true }
        if category == "caches" || category == "logs" {
            // Apple's own caches hold things like iCloud and keychain state: left alone.
            if name.hasPrefix("com.apple.") || name == "CloudKit" || name == "FamilyCircle" || name == "Clair" { return true }
        }
        return false
    }
}

struct JunkItem: Identifiable, Hashable {
    let url: URL
    let size: Int64
    let categoryID: String
    var id: String { url.path }
    var name: String { url.lastPathComponent }
}

struct JunkResult: Identifiable {
    let category: JunkCategory
    var items: [JunkItem]
    var id: String { category.id }
    var total: Int64 { items.reduce(0) { $0 + $1.size } }
}

enum JunkScanner {
    /// Scans every category (off the main thread). Items under 1 KB are left out.
    static func scan(home: URL = FileManager.default.homeDirectoryForCurrentUser,
                     categories: [JunkCategory] = JunkCategory.all) -> [JunkResult] {
        let fm = FileManager.default
        return categories.map { category in
            var items: [JunkItem] = []
            for root in category.roots {
                let folder = home.appendingPathComponent(root)
                guard let children = try? fm.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil, options: []) else { continue }
                for child in children where !JunkCategory.isProtected(child.lastPathComponent, category: category.id) {
                    let size = DiskSize.of(child)
                    if size >= 1024 { items.append(JunkItem(url: child, size: size, categoryID: category.id)) }
                }
            }
            return JunkResult(category: category, items: items.sorted { $0.size > $1.size })
        }
    }

    /// Cleans the items. Returns the bytes freed and the items that couldn't be removed.
    static func clean(_ items: [JunkItem], deleteCachesDirectly: Bool) -> (freed: Int64, failed: [JunkItem]) {
        let fm = FileManager.default
        let caches = Set(JunkCategory.all.filter(\.isCache).map(\.id))
        var freed: Int64 = 0
        var failed: [JunkItem] = []
        for item in items {
            do {
                if item.categoryID == "trash" || (deleteCachesDirectly && caches.contains(item.categoryID)) {
                    try fm.removeItem(at: item.url)
                } else {
                    try fm.trashItem(at: item.url, resultingItemURL: nil)
                }
                freed += item.size
            } catch {
                failed.append(item)
            }
        }
        return (freed, failed)
    }
}

// MARK: - Large & old files

struct BigFile: Identifiable, Hashable {
    let url: URL
    let size: Int64
    let lastAccess: Date?
    var id: String { url.path }

    enum Kind: String, CaseIterable { case video, archive, diskImage, document, other }

    var kind: Kind {
        switch url.pathExtension.lowercased() {
        case "mov", "mp4", "mkv", "avi", "m4v", "webm": return .video
        case "zip", "rar", "7z", "tar", "gz", "tgz", "xz", "bz2": return .archive
        case "dmg", "iso", "img", "pkg", "ipsw", "vmdk", "qcow2", "utm": return .diskImage
        case "pdf", "psd", "key", "pages", "numbers", "docx", "xlsx", "pptx": return .document
        default: return .other
        }
    }
}

enum BigFileScanner {
    /// Files ≥ minSize, or ≥ minSize/5 and not opened for a year. Skips ~/Library, the Trash and app bundles.
    static func scan(home: URL = FileManager.default.homeDirectoryForCurrentUser, minSize: Int64,
                     now: Date = Date(), shouldStop: () -> Bool = { false }) -> [BigFile] {
        let keys: [URLResourceKey] = [.totalFileAllocatedSizeKey, .fileAllocatedSizeKey, .isDirectoryKey, .contentAccessDateKey, .isPackageKey]
        guard let walker = FileManager.default.enumerator(at: home, includingPropertiesForKeys: keys,
                                                          options: [.skipsPackageDescendants], errorHandler: { _, _ in true }) else { return [] }
        let yearAgo = now.addingTimeInterval(-365 * 86_400)
        var result: [BigFile] = []
        for case let url as URL in walker {
            if shouldStop() { break }
            let name = url.lastPathComponent
            if url.deletingLastPathComponent() == home && (name == "Library" || name == ".Trash") {
                walker.skipDescendants()
                continue
            }
            guard let v = try? url.resourceValues(forKeys: Set(keys)) else { continue }
            if v.isDirectory == true {
                if v.isPackage == true && url.pathExtension == "app" { walker.skipDescendants() }
                continue
            }
            let size = Int64(v.totalFileAllocatedSize ?? v.fileAllocatedSize ?? 0)
            let old = (v.contentAccessDate ?? now) < yearAgo
            if size >= minSize || (old && size >= minSize / 5) {
                result.append(BigFile(url: url, size: size, lastAccess: v.contentAccessDate))
            }
        }
        return result.sorted { $0.size > $1.size }
    }
}

// MARK: - Space Lens

struct FolderEntry: Identifiable, Hashable {
    let url: URL
    let size: Int64
    let isDirectory: Bool
    var id: String { url.path }
}

enum SpaceLens {
    static func children(of folder: URL) -> [FolderEntry] {
        let items = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.isDirectoryKey, .isPackageKey],
                                                                 options: [])) ?? []
        return items.map { url in
            let v = try? url.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey])
            let browsable = v?.isDirectory == true && v?.isPackage != true
            return FolderEntry(url: url, size: DiskSize.of(url), isDirectory: browsable)
        }
        .sorted { $0.size > $1.size }
    }
}
