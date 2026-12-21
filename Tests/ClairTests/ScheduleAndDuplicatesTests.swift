import XCTest
@testable import Clair

final class ScheduleAndDuplicatesTests: XCTestCase {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Paris")!
        return c
    }
    private func date(_ day: Int, _ hour: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))!
    }

    func testWeeklyCleanupIsDueAfterItsSlotAndCatchesUp() {
        // Monday 21 December 2026, 12:00 is the slot (weekday 2).
        XCTAssertFalse(CleanupSchedule.isDue(lastRun: date(14, 13), now: date(21, 11), weekday: 2, hour: 12, calendar: calendar))
        XCTAssertTrue(CleanupSchedule.isDue(lastRun: date(14, 13), now: date(21, 12), weekday: 2, hour: 12, calendar: calendar))
        XCTAssertFalse(CleanupSchedule.isDue(lastRun: date(21, 12), now: date(23, 9), weekday: 2, hour: 12, calendar: calendar))
        // The Mac slept on Monday: Wednesday catches up.
        XCTAssertTrue(CleanupSchedule.isDue(lastRun: date(14, 13), now: date(23, 9), weekday: 2, hour: 12, calendar: calendar))
        XCTAssertTrue(CleanupSchedule.isDue(lastRun: nil, now: date(23, 9), weekday: 2, hour: 12, calendar: calendar))
    }

    func testWeeklyCleanupNeverTouchesTheTrashMailOrBackups() {
        let ids = Set(CleanupSchedule.categories.map(\.id))
        XCTAssertTrue(ids.contains("caches"))
        XCTAssertTrue(ids.isDisjoint(with: ["trash", "mail", "backups", "state"]))
    }

    private func folder() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("clair-dup-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        return url
    }

    func testFindsIdenticalFilesOnly() throws {
        let dir = try folder()
        var big = Data(repeating: 7, count: 200_000)
        let a = dir.appendingPathComponent("a.bin"), b = dir.appendingPathComponent("b.bin")
        try big.write(to: a); try big.write(to: b)
        // Same size and same first 64 KB, different end: not a duplicate.
        big[199_999] = 8
        let c = dir.appendingPathComponent("c.bin")
        try big.write(to: c)
        // Small identical files.
        let s1 = dir.appendingPathComponent("s1.txt"), s2 = dir.appendingPathComponent("s2.txt")
        try Data("pareil".utf8).write(to: s1); try Data("pareil".utf8).write(to: s2)
        let old = Date(timeIntervalSince1970: 1_000), new = Date()
        let files: [(url: URL, size: Int64, date: Date)] = [
            (b, 200_000, new), (a, 200_000, old), (c, 200_000, old), (s1, 6, new), (s2, 6, old),
            (dir.appendingPathComponent("gone.bin"), 6, old),
        ]
        let groups = DuplicateFinder.groups(files)
        XCTAssertEqual(groups.count, 2)
        XCTAssertEqual(groups.first?.files, [a, b], "oldest first, the bigger waste first")
        XCTAssertEqual(groups.first?.wasted, 200_000)
        XCTAssertEqual(groups.last?.files, [s2, s1])
        XCTAssertEqual(DuplicateFinder.extraCopies(groups), [b, s1])
    }

    func testCandidatesSkipSmallAndHiddenFiles() throws {
        let home = try folder()
        let docs = home.appendingPathComponent("Documents")
        try FileManager.default.createDirectory(at: docs, withIntermediateDirectories: true)
        try Data(count: 2_000_000).write(to: docs.appendingPathComponent("big.mov"))
        try Data(count: 10).write(to: docs.appendingPathComponent("small.txt"))
        try Data(count: 2_000_000).write(to: docs.appendingPathComponent(".hidden"))
        let found = DuplicateFinder.candidates(home: home).map { $0.url.lastPathComponent }
        XCTAssertEqual(found, ["big.mov"])
    }
}
