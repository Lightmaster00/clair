import AppKit
import Darwin

/// A launch agent or daemon (something that starts by itself).
struct LaunchItem: Identifiable, Hashable {
    enum Scope: String { case user, allUsers, system }

    let url: URL
    let label: String
    let program: String
    let scope: Scope
    var disabled: Bool
    var id: String { url.path }

    var canToggle: Bool { scope == .user }

    static func parse(_ url: URL, scope: Scope, disabledLabels: Set<String>) -> LaunchItem? {
        guard let data = try? Data(contentsOf: url),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] else { return nil }
        let label = plist["Label"] as? String ?? url.deletingPathExtension().lastPathComponent
        let program = plist["Program"] as? String ?? (plist["ProgramArguments"] as? [String])?.first ?? ""
        let disabledInPlist = plist["Disabled"] as? Bool ?? false
        return LaunchItem(url: url, label: label, program: program, scope: scope,
                          disabled: disabledInPlist || disabledLabels.contains(label))
    }
}

enum LaunchItems {
    static func all() -> [LaunchItem] {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let disabled = disabledLabels()
        let sources: [(String, LaunchItem.Scope)] = [
            (home.appendingPathComponent("Library/LaunchAgents").path, .user),
            ("/Library/LaunchAgents", .allUsers),
            ("/Library/LaunchDaemons", .system),
        ]
        var result: [LaunchItem] = []
        for (folder, scope) in sources {
            let items = (try? FileManager.default.contentsOfDirectory(at: URL(fileURLWithPath: folder), includingPropertiesForKeys: nil)) ?? []
            result += items.filter { $0.pathExtension == "plist" }
                .compactMap { LaunchItem.parse($0, scope: scope, disabledLabels: disabled) }
        }
        return result.sorted { $0.label.localizedCaseInsensitiveCompare($1.label) == .orderedAscending }
    }

    /// Labels disabled with `launchctl disable` for this user.
    static func disabledLabels() -> Set<String> {
        guard let out = Shell.run("/bin/launchctl", ["print-disabled", "gui/\(getuid())"]) else { return [] }
        return parseDisabled(out)
    }

    /// Lines look like: "com.vendor.agent" => disabled (or => true on older systems).
    static func parseDisabled(_ text: String) -> Set<String> {
        var labels = Set<String>()
        for line in text.split(separator: "\n") {
            let parts = line.components(separatedBy: "=>")
            guard parts.count == 2 else { continue }
            let value = parts[1].trimmingCharacters(in: .whitespaces)
            guard value == "disabled" || value == "true" else { continue }
            labels.insert(parts[0].trimmingCharacters(in: CharacterSet(charactersIn: " \t\"")))
        }
        return labels
    }

    /// Stops a user agent and keeps it from starting again (or the reverse).
    static func setEnabled(_ item: LaunchItem, _ enabled: Bool) {
        guard item.canToggle else { return }
        let domain = "gui/\(getuid())"
        if enabled {
            _ = Shell.run("/bin/launchctl", ["enable", "\(domain)/\(item.label)"])
            _ = Shell.run("/bin/launchctl", ["bootstrap", domain, item.url.path])
        } else {
            _ = Shell.run("/bin/launchctl", ["bootout", "\(domain)/\(item.label)"])
            _ = Shell.run("/bin/launchctl", ["disable", "\(domain)/\(item.label)"])
        }
    }
}

/// A running process using a lot of CPU or memory.
struct HeavyProcess: Identifiable, Hashable {
    let pid: Int32
    let cpu: Double
    let memory: Int64
    let name: String
    var id: Int32 { pid }

    /// Parses `ps -Aceo pid=,pcpu=,rss=,comm=`.
    static func parse(_ text: String) -> [HeavyProcess] {
        text.split(separator: "\n").compactMap { line in
            let parts = line.split(separator: " ", maxSplits: 3, omittingEmptySubsequences: true)
            guard parts.count == 4, let pid = Int32(parts[0]), let cpu = Double(parts[1].replacingOccurrences(of: ",", with: ".")),
                  let rss = Int64(parts[2]) else { return nil }
            return HeavyProcess(pid: pid, cpu: cpu, memory: rss * 1024, name: String(parts[3]))
        }
    }

    static func top() -> (cpu: [HeavyProcess], memory: [HeavyProcess]) {
        let all = parse(Shell.run("/bin/ps", ["-Aceo", "pid=,pcpu=,rss=,comm="]) ?? "")
        return (Array(all.sorted { $0.cpu > $1.cpu }.prefix(8)), Array(all.sorted { $0.memory > $1.memory }.prefix(8)))
    }

    var app: NSRunningApplication? { NSRunningApplication(processIdentifier: pid) }
}

/// Maintenance tasks (most need the administrator password).
struct MaintenanceTask: Identifiable {
    let id: String
    let title: String
    let detail: String
    let symbol: String
    let command: String
    let needsAdmin: Bool

    static var all: [MaintenanceTask] {
        [
            MaintenanceTask(id: "ram", title: S.mFreeRAM, detail: S.mFreeRAMDetail, symbol: "memorychip",
                            command: "/usr/sbin/purge", needsAdmin: true),
            MaintenanceTask(id: "dns", title: S.mFlushDNS, detail: S.mFlushDNSDetail, symbol: "network",
                            command: "/usr/bin/dscacheutil -flushcache; /usr/bin/killall -HUP mDNSResponder", needsAdmin: true),
            MaintenanceTask(id: "spotlight", title: S.mSpotlight, detail: S.mSpotlightDetail, symbol: "magnifyingglass",
                            command: "/usr/bin/mdutil -E /", needsAdmin: true),
            MaintenanceTask(id: "snapshots", title: S.mSnapshots, detail: S.mSnapshotsDetail, symbol: "clock.arrow.circlepath",
                            command: "/usr/bin/tmutil thinlocalsnapshots / 999999999999 4", needsAdmin: true),
            MaintenanceTask(id: "launchservices", title: S.mLaunchServices, detail: S.mLaunchServicesDetail, symbol: "square.grid.3x3",
                            command: "/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -kill -r -domain local -domain system -domain user",
                            needsAdmin: false),
        ]
    }

    /// Runs the task; returns an error message, or nil when it worked.
    @MainActor
    func run() -> String? {
        if needsAdmin { return Shell.runAsAdmin(command) }
        return Shell.run("/bin/sh", ["-c", command]) == nil ? S.failed : nil
    }
}

// MARK: - Live system stats (menu bar)

struct SystemStats: Equatable {
    var diskFree: Int64 = 0
    var diskTotal: Int64 = 0
    var memoryUsed: Int64 = 0
    var memoryTotal: Int64 = 0
    var cpu: Double = 0
    var trash: Int64 = 0

    var diskUsedFraction: Double { diskTotal > 0 ? 1 - Double(diskFree) / Double(diskTotal) : 0 }
    var memoryFraction: Double { memoryTotal > 0 ? Double(memoryUsed) / Double(memoryTotal) : 0 }
}

@MainActor
final class StatsModel: ObservableObject {
    @Published private(set) var stats = SystemStats()
    private var timer: Timer?
    private var previousTicks: (used: UInt64, total: UInt64)?

    init() {
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
    }

    func refresh() {
        var s = stats
        let root = URL(fileURLWithPath: "/")
        if let v = try? root.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeTotalCapacityKey]) {
            s.diskFree = v.volumeAvailableCapacityForImportantUsage ?? 0
            s.diskTotal = Int64(v.volumeTotalCapacity ?? 0)
        }
        s.memoryTotal = Int64(ProcessInfo.processInfo.physicalMemory)
        s.memoryUsed = Self.memoryUsed()
        if let ticks = Self.cpuTicks() {
            if let prev = previousTicks, ticks.total > prev.total {
                s.cpu = Double(ticks.used - prev.used) / Double(ticks.total - prev.total)
            }
            previousTicks = ticks
        }
        stats = s
        let trash = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".Trash")
        DispatchQueue.global(qos: .utility).async {
            let size = DiskSize.of(trash)
            DispatchQueue.main.async { [weak self] in self?.stats.trash = size }
        }
    }

    /// App memory + wired + compressed, like Activity Monitor's "Memory Used".
    private static func memoryUsed() -> Int64 {
        var info = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return 0 }
        let page = Int64(vm_kernel_page_size)
        let app = Int64(info.internal_page_count) - Int64(info.purgeable_count)
        return (app + Int64(info.wire_count) + Int64(info.compressor_page_count)) * page
    }

    private static func cpuTicks() -> (used: UInt64, total: UInt64)? {
        var info = host_cpu_load_info()
        var count = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return nil }
        let user = UInt64(info.cpu_ticks.0), system = UInt64(info.cpu_ticks.1)
        let idle = UInt64(info.cpu_ticks.2), nice = UInt64(info.cpu_ticks.3)
        return (user + system + nice, user + system + idle + nice)
    }
}
