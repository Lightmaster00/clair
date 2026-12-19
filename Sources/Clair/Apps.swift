import AppKit
import CoreServices

/// An installed app.
struct InstalledApp: Identifiable, Hashable {
    let url: URL
    let name: String
    let bundleID: String
    let version: String
    let feedURL: String?
    let fromAppStore: Bool
    var id: String { url.path }

    var icon: NSImage { NSWorkspace.shared.icon(forFile: url.path) }

    static func load(_ url: URL) -> InstalledApp? {
        guard let bundle = Bundle(url: url), let id = bundle.bundleIdentifier else { return nil }
        let info = bundle.infoDictionary ?? [:]
        let name = (info["CFBundleDisplayName"] as? String) ?? (info["CFBundleName"] as? String) ?? url.deletingPathExtension().lastPathComponent
        let version = (info["CFBundleShortVersionString"] as? String) ?? (info["CFBundleVersion"] as? String) ?? "?"
        let receipt = url.appendingPathComponent("Contents/_MASReceipt/receipt")
        return InstalledApp(url: url, name: name, bundleID: id, version: version, feedURL: info["SUFeedURL"] as? String,
                            fromAppStore: FileManager.default.fileExists(atPath: receipt.path))
    }
}

enum AppCatalog {
    /// Apps in /Applications and ~/Applications (and one level of subfolders). Apple's own apps are left out.
    static func installed() -> [InstalledApp] {
        let fm = FileManager.default
        let roots = [URL(fileURLWithPath: "/Applications"), fm.homeDirectoryForCurrentUser.appendingPathComponent("Applications")]
        var urls: [URL] = []
        for root in roots {
            for item in (try? fm.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)) ?? [] {
                if item.pathExtension == "app" {
                    urls.append(item)
                } else if (try? item.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true {
                    urls += ((try? fm.contentsOfDirectory(at: item, includingPropertiesForKeys: nil)) ?? []).filter { $0.pathExtension == "app" }
                }
            }
        }
        return urls.compactMap(InstalledApp.load)
            .filter { !$0.bundleID.hasPrefix("com.apple.") }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

}

/// Files an app leaves around in ~/Library.
enum Leftovers {
    /// Where an app's files usually live (relative to home).
    static func candidates(bundleID: String, name: String) -> [String] {
        var paths = [
            "Library/Application Support/\(bundleID)",
            "Library/Application Support/\(name)",
            "Library/Caches/\(bundleID)",
            "Library/Caches/\(name)",
            "Library/Preferences/\(bundleID).plist",
            "Library/Containers/\(bundleID)",
            "Library/Application Scripts/\(bundleID)",
            "Library/Saved Application State/\(bundleID).savedState",
            "Library/HTTPStorages/\(bundleID)",
            "Library/HTTPStorages/\(bundleID).binarycookies",
            "Library/WebKit/\(bundleID)",
            "Library/Cookies/\(bundleID).binarycookies",
            "Library/Logs/\(name)",
            "Library/Logs/\(bundleID)",
        ]
        if name.isEmpty || name.count < 3 || !isSafeComponent(name) {
            // A too-short name would match unrelated folders; a name holding "/" or
            // starting with "." (an app can call itself "../../Documents") would
            // point outside ~/Library.
            paths.removeAll { $0.hasSuffix("/\(name)") }
        }
        // The bundle ID is read from the app too: the same rule applies.
        guard isSafeComponent(bundleID) else { return paths.filter { !$0.contains(bundleID) } }
        return paths
    }

    /// A single path component that cannot leave the folder it is appended to.
    static func isSafeComponent(_ s: String) -> Bool {
        !s.isEmpty && !s.hasPrefix(".") && !s.contains("/") && !s.contains(":") && !s.contains("\0")
    }

    /// Whether a file name names this bundle ID as whole dot-separated parts:
    /// "com.vendor.App" is in "TEAMID.com.vendor.App" and "com.vendor.App.helper.plist",
    /// never in "com.vendor.AppBeta".
    static func mentions(_ fileName: String, bundleID: String) -> Bool {
        let parts = fileName.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
        let id = bundleID.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
        guard !id.isEmpty, parts.count >= id.count else { return false }
        for start in 0...(parts.count - id.count) where Array(parts[start..<(start + id.count)]) == id {
            return true
        }
        return false
    }

    /// Existing leftovers for an app, plus launch agents and ByHost preferences that name its bundle ID.
    /// `otherInstalledIDs`: bundle IDs of the other installed apps. A file that names one of them
    /// with a longer ID ("com.vendor.App.Beta" when removing "com.vendor.App") is theirs and is kept.
    static func find(bundleID: String, name: String, otherInstalledIDs: [String] = [],
                     home: URL = FileManager.default.homeDirectoryForCurrentUser) -> [URL] {
        let fm = FileManager.default
        var found = candidates(bundleID: bundleID, name: name)
            .map { home.appendingPathComponent($0) }
            .filter { fm.fileExists(atPath: $0.path) }
        guard isSafeComponent(bundleID) else { return found }
        let longerIDs = otherInstalledIDs.filter { $0 != bundleID && mentions($0, bundleID: bundleID) }
        for folder in ["Library/LaunchAgents", "Library/Preferences/ByHost", "Library/Group Containers"] {
            let dir = home.appendingPathComponent(folder)
            for item in (try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? [] {
                let fileName = item.lastPathComponent
                guard mentions(fileName, bundleID: bundleID),
                      !longerIDs.contains(where: { mentions(fileName, bundleID: $0) }) else { continue }
                found.append(item)
            }
        }
        var seen = Set<String>()
        return found.filter { seen.insert($0.standardizedFileURL.path).inserted }
    }

    /// Looks like a reverse-DNS bundle identifier ("com.vendor.App").
    static func looksLikeBundleID(_ s: String) -> Bool {
        let parts = s.split(separator: ".")
        guard parts.count >= 3, let first = parts.first, ["com", "org", "net", "io", "de", "fr", "co", "app", "dev", "me", "ch", "uk", "us", "jp"].contains(String(first)) else { return false }
        return parts.allSatisfy { !$0.isEmpty && $0.allSatisfy { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" } }
    }

    /// Leftovers of apps that are no longer installed.
    static func orphans(installed: Set<String>, home: URL = FileManager.default.homeDirectoryForCurrentUser) -> [(bundleID: String, urls: [URL])] {
        let fm = FileManager.default
        var byID: [String: [URL]] = [:]
        for folder in ["Library/Application Support", "Library/Caches", "Library/Containers", "Library/Preferences",
                       "Library/Saved Application State", "Library/HTTPStorages", "Library/WebKit"] {
            for item in (try? fm.contentsOfDirectory(at: home.appendingPathComponent(folder), includingPropertiesForKeys: nil)) ?? [] {
                var id = item.lastPathComponent
                for ext in [".plist", ".savedState", ".binarycookies"] where id.hasSuffix(ext) { id.removeLast(ext.count) }
                guard looksLikeBundleID(id), !id.hasPrefix("com.apple."), !installed.contains(id),
                      NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) == nil else { continue }
                byID[id, default: []].append(item)
            }
        }
        return byID.map { ($0.key, $0.value) }.sorted { $0.bundleID < $1.bundleID }
    }
}

// MARK: - Updates

struct AppUpdate: Identifiable, Hashable {
    let app: InstalledApp
    let latest: String
    let link: URL?
    var id: String { app.id }
}

enum UpdateChecker {
    /// Compares "1.2.10" and "1.2.9" component by component.
    static func isNewer(_ a: String, than b: String) -> Bool {
        let pa = a.split(whereSeparator: { $0 == "." || $0 == "-" || $0 == " " }).map { Int($0.filter(\.isNumber)) ?? 0 }
        let pb = b.split(whereSeparator: { $0 == "." || $0 == "-" || $0 == " " }).map { Int($0.filter(\.isNumber)) ?? 0 }
        for i in 0..<max(pa.count, pb.count) {
            let x = i < pa.count ? pa[i] : 0
            let y = i < pb.count ? pb[i] : 0
            if x != y { return x > y }
        }
        return false
    }

    /// The newest version in a Sparkle appcast.
    static func latestInAppcast(_ data: Data) -> (version: String, link: URL?)? {
        let parser = AppcastParser()
        let xml = XMLParser(data: data)
        xml.delegate = parser
        xml.shouldProcessNamespaces = false
        guard xml.parse() else { return nil }
        return parser.items.max { isNewer($1.version, than: $0.version) }.map { ($0.version, $0.link) }
    }

    static func check(_ app: InstalledApp) async -> AppUpdate? {
        if app.fromAppStore {
            guard let url = URL(string: "https://itunes.apple.com/lookup?bundleId=\(app.bundleID)"),
                  let response = try? await URLSession.shared.data(from: url),
                  let json = try? JSONSerialization.jsonObject(with: response.0) as? [String: Any],
                  let first = (json["results"] as? [[String: Any]])?.first,
                  let version = first["version"] as? String, isNewer(version, than: app.version) else { return nil }
            return AppUpdate(app: app, latest: version, link: (first["trackViewUrl"] as? String).flatMap(URL.init(string:)))
        }
        guard let feed = app.feedURL, let url = URL(string: feed), url.scheme == "https",
              let response = try? await URLSession.shared.data(from: url),
              let latest = latestInAppcast(response.0), isNewer(latest.version, than: app.version) else { return nil }
        return AppUpdate(app: app, latest: latest.version, link: latest.link)
    }
}

final class AppcastParser: NSObject, XMLParserDelegate {
    struct Item { var version: String; var link: URL? }
    private(set) var items: [Item] = []
    private var current: Item?
    private var text = ""

    func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?,
                attributes: [String: String] = [:]) {
        text = ""
        if name == "item" { current = Item(version: "") }
        if name == "enclosure", current != nil {
            if let v = attributes["sparkle:shortVersionString"] ?? attributes["sparkle:version"], current?.version.isEmpty == true {
                current?.version = v
            }
            if let u = attributes["url"] { current?.link = URL(string: u) }
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) { text += string }

    func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if name == "sparkle:shortVersionString", !value.isEmpty { current?.version = value }
        if name == "sparkle:version", !value.isEmpty, current?.version.isEmpty == true { current?.version = value }
        if name == "item", let item = current {
            if !item.version.isEmpty { items.append(item) }
            current = nil
        }
    }
}
