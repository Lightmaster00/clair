import CryptoKit
import Foundation

/// Files with exactly the same content: same size, then same first 64 KB, then same SHA-256.
struct DuplicateGroup: Identifiable, Hashable {
    let size: Int64
    /// Oldest first: the one kept by default.
    let files: [URL]
    var id: String { files.map(\.path).joined(separator: "|") }
    /// Space freed by keeping only one.
    var wasted: Int64 { size * Int64(files.count - 1) }
}

enum DuplicateFinder {
    static let minSize: Int64 = 1_048_576
    /// Your folders; ~/Library, apps and hidden files are never looked at.
    static let folders = ["Desktop", "Documents", "Downloads", "Pictures", "Movies", "Music"]

    static func candidates(home: URL = FileManager.default.homeDirectoryForCurrentUser, minSize: Int64 = minSize,
                           shouldStop: () -> Bool = { false }) -> [(url: URL, size: Int64, date: Date)] {
        let keys: [URLResourceKey] = [.fileSizeKey, .isRegularFileKey, .isSymbolicLinkKey, .creationDateKey]
        var result: [(url: URL, size: Int64, date: Date)] = []
        for folder in folders {
            guard let walker = FileManager.default.enumerator(at: home.appendingPathComponent(folder), includingPropertiesForKeys: keys,
                                                              options: [.skipsHiddenFiles, .skipsPackageDescendants], errorHandler: { _, _ in true }) else { continue }
            for case let url as URL in walker {
                if shouldStop() { return result }
                guard let v = try? url.resourceValues(forKeys: Set(keys)), v.isRegularFile == true, v.isSymbolicLink != true,
                      let size = v.fileSize, Int64(size) >= minSize else { continue }
                result.append((url, Int64(size), v.creationDate ?? .distantPast))
            }
        }
        return result
    }

    /// Groups the files whose content is identical. Reads only what it must: files of a unique size are never opened.
    static func groups(_ files: [(url: URL, size: Int64, date: Date)], shouldStop: () -> Bool = { false }) -> [DuplicateGroup] {
        var groups: [DuplicateGroup] = []
        for (size, sameSize) in Dictionary(grouping: files, by: \.size) where sameSize.count > 1 {
            for (head, sameHead) in Dictionary(grouping: sameSize, by: { digest($0.url, limit: 65_536) }) where head != nil && sameHead.count > 1 {
                if shouldStop() { return groups }
                // Up to 64 KB, the first bytes are the whole file.
                var byContent: [[(url: URL, size: Int64, date: Date)]] = [sameHead]
                if size > 65_536 {
                    let whole = Dictionary(grouping: sameHead) { digest($0.url, limit: nil) }
                    byContent = whole.compactMap { key, value in key == nil ? nil : value }
                }
                for same in byContent where same.count > 1 {
                    let ordered = same.sorted { a, b in a.date != b.date ? a.date < b.date : a.url.path < b.url.path }
                    groups.append(DuplicateGroup(size: size, files: ordered.map(\.url)))
                }
            }
        }
        return groups.sorted { $0.wasted > $1.wasted }
    }

    /// SHA-256 of the file (or of its first `limit` bytes); nil when it can't be read.
    static func digest(_ url: URL, limit: Int?) -> String? {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        var hasher = SHA256()
        var left = limit ?? .max
        while left > 0 {
            guard let chunk = try? handle.read(upToCount: min(1_048_576, left)), !chunk.isEmpty else { break }
            hasher.update(data: chunk)
            left -= chunk.count
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }

    /// The copies to trash when keeping one per group (the oldest).
    static func extraCopies(_ groups: [DuplicateGroup]) -> Set<URL> { Set(groups.flatMap { $0.files.dropFirst() }) }
}
