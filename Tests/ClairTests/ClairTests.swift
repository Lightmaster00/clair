import XCTest
@testable import Clair

final class JunkTests: XCTestCase {
    func testProtectedItems() {
        XCTAssertTrue(JunkCategory.isProtected("com.apple.Safari", category: "caches"))
        XCTAssertTrue(JunkCategory.isProtected(".DS_Store", category: "logs"))
        XCTAssertFalse(JunkCategory.isProtected("com.spotify.client", category: "caches"))
        XCTAssertFalse(JunkCategory.isProtected(".hidden-file", category: "trash"))
    }

    func testScanAndCleanInTemporaryHome() throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("clair-\(UUID().uuidString)")
        let caches = home.appendingPathComponent("Library/Caches")
        try FileManager.default.createDirectory(at: caches.appendingPathComponent("com.vendor.app"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: caches.appendingPathComponent("com.apple.keep"), withIntermediateDirectories: true)
        try Data(count: 64 * 1024).write(to: caches.appendingPathComponent("com.vendor.app/blob"))
        try Data(count: 64 * 1024).write(to: caches.appendingPathComponent("com.apple.keep/blob"))
        defer { try? FileManager.default.removeItem(at: home) }

        let results = JunkScanner.scan(home: home, categories: JunkCategory.all.filter { $0.id == "caches" })
        XCTAssertEqual(results.first?.items.map(\.name), ["com.vendor.app"])
        let cleaned = JunkScanner.clean(results.first!.items, deleteCachesDirectly: true)
        XCTAssertTrue(cleaned.failed.isEmpty)
        XCTAssertFalse(FileManager.default.fileExists(atPath: caches.appendingPathComponent("com.vendor.app").path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: caches.appendingPathComponent("com.apple.keep").path))
    }
}

final class AppTests: XCTestCase {
    func testLeftoverCandidates() {
        let c = Leftovers.candidates(bundleID: "com.vendor.Tool", name: "Tool")
        XCTAssertTrue(c.contains("Library/Preferences/com.vendor.Tool.plist"))
        XCTAssertTrue(c.contains("Library/Application Support/Tool"))
        // Very short names would match unrelated folders.
        XCTAssertFalse(Leftovers.candidates(bundleID: "com.x.Go", name: "Go").contains("Library/Application Support/Go"))
    }

    func testNamesThatWouldLeaveLibraryAreIgnored() {
        let c = Leftovers.candidates(bundleID: "com.evil.app", name: "../../Documents")
        XCTAssertFalse(c.contains { $0.contains("..") })
        XCTAssertFalse(Leftovers.candidates(bundleID: "com.x.y", name: ".Trash").contains { $0.hasSuffix("/.Trash") })
        XCTAssertTrue(Leftovers.candidates(bundleID: "../../Desktop", name: "Tool").allSatisfy { !$0.contains("Desktop") })
    }

    func testMentionsMatchesWholeParts() {
        XCTAssertTrue(Leftovers.mentions("TEAMID.com.vendor.App", bundleID: "com.vendor.App"))
        XCTAssertTrue(Leftovers.mentions("com.vendor.App.helper.plist", bundleID: "com.vendor.App"))
        XCTAssertFalse(Leftovers.mentions("com.vendor.AppBeta.plist", bundleID: "com.vendor.App"))
        XCTAssertFalse(Leftovers.mentions("org.com.vendor", bundleID: "com.vendor.App"))
    }

    func testFindKeepsFilesOfAnotherInstalledApp() throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("clair-\(UUID().uuidString)")
        let agents = home.appendingPathComponent("Library/LaunchAgents")
        try FileManager.default.createDirectory(at: agents, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }
        for file in ["com.vendor.App.agent.plist", "com.vendor.App.Beta.agent.plist", "com.vendor.AppOther.plist"] {
            try Data().write(to: agents.appendingPathComponent(file))
        }
        let found = Leftovers.find(bundleID: "com.vendor.App", name: "App",
                                   otherInstalledIDs: ["com.vendor.App", "com.vendor.App.Beta"], home: home)
        XCTAssertEqual(found.map(\.lastPathComponent), ["com.vendor.App.agent.plist"])
    }

    func testBundleIDShape() {
        XCTAssertTrue(Leftovers.looksLikeBundleID("com.spotify.client"))
        XCTAssertFalse(Leftovers.looksLikeBundleID("Google"))
        XCTAssertFalse(Leftovers.looksLikeBundleID("foo.bar"))
        XCTAssertFalse(Leftovers.looksLikeBundleID("com.vendor app.x"))
    }

    func testVersionCompare() {
        XCTAssertTrue(UpdateChecker.isNewer("2.10.1", than: "2.9"))
        XCTAssertFalse(UpdateChecker.isNewer("1.0", than: "1.0.0"))
        XCTAssertTrue(UpdateChecker.isNewer("1.0 (42)", than: "1.0 (41)"))
    }

    func testAppcast() {
        let xml = """
        <?xml version="1.0"?>
        <rss xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle" version="2.0"><channel>
        <item><title>1.2</title><sparkle:shortVersionString>1.2</sparkle:shortVersionString>
          <enclosure url="https://x.com/1.2.zip" sparkle:version="120"/></item>
        <item><title>1.10</title><enclosure url="https://x.com/1.10.zip" sparkle:shortVersionString="1.10" sparkle:version="200"/></item>
        </channel></rss>
        """
        let latest = UpdateChecker.latestInAppcast(Data(xml.utf8))
        XCTAssertEqual(latest?.version, "1.10")
        XCTAssertEqual(latest?.link?.absoluteString, "https://x.com/1.10.zip")
    }
}

final class OptimizeTests: XCTestCase {
    func testParseProcesses() {
        let out = "  123  12.5  204800 Safari\n 456 0,3 1024 Code Helper (Renderer)\nbad line\n"
        let p = HeavyProcess.parse(out)
        XCTAssertEqual(p.count, 2)
        XCTAssertEqual(p[0].memory, 204800 * 1024)
        XCTAssertEqual(p[1].name, "Code Helper (Renderer)")
        XCTAssertEqual(p[1].cpu, 0.3, accuracy: 0.001)
    }

    func testParseDisabled() {
        let out = """
        disabled services = {
            "com.vendor.agent" => disabled
            "com.other.agent" => enabled
            "com.old.agent" => true
        }
        """
        XCTAssertEqual(LaunchItems.parseDisabled(out), ["com.vendor.agent", "com.old.agent"])
    }
}

@MainActor
final class UpdaterTests: XCTestCase {
    func testVersionComparison() { XCTAssertTrue(Updater.isNewer("1.0.1", than: "1.0.0")) }
}
