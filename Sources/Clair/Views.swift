import AppKit
import SwiftUI

enum Screen: String, CaseIterable, Identifiable {
    case smartScan, cleanup, largeFiles, duplicates, spaceLens, uninstaller, leftovers, updates, optimization, maintenance
    var id: String { rawValue }

    var title: String {
        switch self {
        case .smartScan: return S.navSmartScan
        case .cleanup: return S.navCleanup
        case .largeFiles: return S.navLargeFiles
        case .duplicates: return S.navDuplicates
        case .spaceLens: return S.navSpaceLens
        case .uninstaller: return S.navUninstaller
        case .leftovers: return S.navLeftovers
        case .updates: return S.navUpdates
        case .optimization: return S.navOptimization
        case .maintenance: return S.navMaintenance
        }
    }

    var symbol: String {
        switch self {
        case .smartScan: return "sparkles"
        case .cleanup: return "bubbles.and.sparkles"
        case .largeFiles: return "doc.on.doc"
        case .duplicates: return "square.on.square"
        case .spaceLens: return "chart.pie"
        case .uninstaller: return "trash.square"
        case .leftovers: return "puzzlepiece.extension"
        case .updates: return "arrow.down.app"
        case .optimization: return "gauge.with.dots.needle.67percent"
        case .maintenance: return "wrench.and.screwdriver"
        }
    }
}

@MainActor
struct MainView: View {
    @StateObject private var model = ClairModel()
    @State private var screen: Screen? = .smartScan

    var body: some View {
        NavigationSplitView {
            List(selection: $screen) {
                Section {
                    Label(Screen.smartScan.title, systemImage: Screen.smartScan.symbol).tag(Screen.smartScan)
                }
                Section(S.sectionCleanup) {
                    ForEach([Screen.cleanup, .largeFiles, .duplicates, .spaceLens]) { s in Label(s.title, systemImage: s.symbol).tag(s) }
                }
                Section(S.sectionApps) {
                    ForEach([Screen.uninstaller, .leftovers, .updates]) { s in Label(s.title, systemImage: s.symbol).tag(s) }
                }
                Section(S.sectionSpeed) {
                    ForEach([Screen.optimization, .maintenance]) { s in Label(s.title, systemImage: s.symbol).tag(s) }
                }
            }
            .navigationSplitViewColumnWidth(min: 200, ideal: 220)
        } detail: {
            Group {
                switch screen ?? .smartScan {
                case .smartScan: SmartScanView(model: model, go: { screen = $0 })
                case .cleanup: CleanupView(model: model)
                case .largeFiles: LargeFilesView(model: model)
                case .duplicates: DuplicatesView()
                case .spaceLens: SpaceLensView()
                case .uninstaller: UninstallerView(model: model)
                case .leftovers: LeftoversView(model: model)
                case .updates: UpdatesView(model: model)
                case .optimization: OptimizationView(model: model)
                case .maintenance: MaintenanceView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay {
                if let busy = model.busy {
                    VStack(spacing: 10) { ProgressView(); Text(busy) }
                        .padding(24)
                        .background(RoundedRectangle(cornerRadius: 14).fill(.regularMaterial))
                }
            }
        }
        .frame(minWidth: 900, minHeight: 600)
    }
}

/// Big title + subtitle at the top of a screen.
struct ScreenHeader<Trailing: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.system(size: 26, weight: .bold))
                Text(subtitle).foregroundStyle(.secondary)
            }
            Spacer()
            trailing
        }
        .padding(.horizontal, 24)
        .padding(.top, 20)
        .padding(.bottom, 12)
    }
}

// MARK: - Smart Scan

@MainActor
struct SmartScanView: View {
    @ObservedObject var model: ClairModel
    let go: (Screen) -> Void
    @State private var scanned = false

    private var bastionInstalled: Bool {
        NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.lightmaster.bastion") != nil
    }

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: S.navSmartScan, subtitle: S.smartScanSubtitle) { EmptyView() }
            ScrollView {
                VStack(spacing: 14) {
                    if !scanned && !model.scanningJunk {
                        VStack(spacing: 16) {
                            Image(systemName: "sparkles").font(.system(size: 64, weight: .light)).foregroundStyle(.tint)
                            Text(S.smartScanIntro).multilineTextAlignment(.center).foregroundStyle(.secondary).frame(maxWidth: 460)
                            Button { Task { await run() } } label: { Text(S.scan).frame(width: 140) }
                                .controlSize(.large).buttonStyle(.borderedProminent)
                        }
                        .padding(.top, 60)
                    } else {
                        card(S.navCleanup, "bubbles.and.sparkles",
                             model.scanningJunk ? S.scanning : S.canFree(Bytes.format(model.selectedJunkTotal)),
                             action: model.selectedJunkTotal > 0 ? S.clean : nil) { Task { await model.cleanJunk() } } open: { go(.cleanup) }
                        card(S.navUpdates, "arrow.down.app",
                             model.checkingUpdates ? S.scanning : S.updatesFound(model.updates.count),
                             action: nil, run: {}) { go(.updates) }
                        card(S.navLeftovers, "puzzlepiece.extension",
                             model.loadingApps ? S.scanning : S.orphansFound(model.orphans.count),
                             action: nil, run: {}) { go(.leftovers) }
                        card(S.protection, "shield.lefthalf.filled",
                             bastionInstalled ? S.protectionBastion : S.protectionNoBastion,
                             action: bastionInstalled ? S.openBastion : S.getBastion, run: openBastion) {}
                        if let freed = model.lastFreed {
                            Label(S.freed(Bytes.format(freed)), systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                        }
                        Button(S.scanAgain) { Task { await run() } }.padding(.top, 6)
                    }
                }
                .padding(24)
            }
        }
    }

    private func run() async {
        scanned = true
        async let junk: Void = model.scanJunk()
        async let updates: Void = model.checkUpdates()
        _ = await (junk, updates)
    }

    private func openBastion() {
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.lightmaster.bastion") {
            NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
        } else if let url = URL(string: "https://github.com/Lightmaster00/bastion/releases/latest") {
            NSWorkspace.shared.open(url)
        }
    }

    private func card(_ title: String, _ symbol: String, _ status: String, action: String?, run: @escaping () -> Void,
                      open: @escaping () -> Void) -> some View {
        HStack(spacing: 14) {
            Image(systemName: symbol).font(.system(size: 26)).foregroundStyle(.tint).frame(width: 44)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline)
                Text(status).foregroundStyle(.secondary)
            }
            Spacer()
            if let action { Button(action, action: run).buttonStyle(.borderedProminent) }
            Button(S.details, action: open)
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.primary.opacity(0.05)))
    }
}

// MARK: - Cleanup

@MainActor
struct CleanupView: View {
    @ObservedObject var model: ClairModel
    @ObservedObject private var prefs = Prefs.shared

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: S.navCleanup, subtitle: S.cleanupSubtitle) {
                HStack {
                    if model.scanningJunk { ProgressView().controlSize(.small) }
                    Button(S.scan) { Task { await model.scanJunk() } }.disabled(model.scanningJunk)
                    Button(S.cleanAmount(Bytes.format(model.selectedJunkTotal))) { Task { await model.cleanJunk() } }
                        .buttonStyle(.borderedProminent)
                        .disabled(model.selectedJunkTotal == 0 || model.scanningJunk)
                }
            }
            if let freed = model.lastFreed {
                Label(S.freed(Bytes.format(freed)), systemImage: "checkmark.circle.fill").foregroundStyle(.green).padding(.bottom, 8)
            }
            List {
                ForEach(model.junk) { result in
                    Section {
                        DisclosureGroup {
                            ForEach(result.items.prefix(200)) { item in
                                Toggle(isOn: binding(item.id)) {
                                    HStack {
                                        Text(item.name).lineLimit(1)
                                        Spacer()
                                        Text(Bytes.format(item.size)).monospacedDigit().foregroundStyle(.secondary)
                                    }
                                }
                                .contextMenu { Button(S.revealInFinder) { NSWorkspace.shared.activateFileViewerSelecting([item.url]) } }
                            }
                        } label: {
                            HStack {
                                Toggle(isOn: categoryBinding(result)) { EmptyView() }.labelsHidden()
                                Image(systemName: result.category.symbol).frame(width: 22)
                                VStack(alignment: .leading) {
                                    Text(result.category.title).font(.headline)
                                    Text(result.category.detail).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text(Bytes.format(result.total)).monospacedDigit()
                            }
                        }
                    }
                }
            }
            .overlay { if model.junk.isEmpty && !model.scanningJunk { Text(S.pressScan).foregroundStyle(.secondary) } }
            HStack {
                Toggle(S.deleteCachesDirectly, isOn: $prefs.deleteCachesDirectly).toggleStyle(.checkbox)
                Spacer()
                Text(S.fullDiskHint).font(.caption).foregroundStyle(.secondary)
            }
            .padding(12)
        }
        .task { if model.junk.isEmpty { await model.scanJunk() } }
    }

    private func binding(_ id: String) -> Binding<Bool> {
        Binding(get: { model.selectedJunk.contains(id) },
                set: { on in if on { model.selectedJunk.insert(id) } else { model.selectedJunk.remove(id) } })
    }

    private func categoryBinding(_ result: JunkResult) -> Binding<Bool> {
        let ids = Set(result.items.map(\.id))
        return Binding(get: { !ids.isEmpty && ids.isSubset(of: model.selectedJunk) },
                       set: { on in if on { model.selectedJunk.formUnion(ids) } else { model.selectedJunk.subtract(ids) } })
    }
}

// MARK: - Large & old files

@MainActor
struct LargeFilesView: View {
    @ObservedObject var model: ClairModel
    @State private var kind: BigFile.Kind?

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: S.navLargeFiles, subtitle: S.largeFilesSubtitle) {
                HStack {
                    Picker(S.minimum, selection: $model.minBigSize) {
                        Text("50 MB").tag(Int64(50 * 1_048_576))
                        Text("100 MB").tag(Int64(100 * 1_048_576))
                        Text("500 MB").tag(Int64(500 * 1_048_576))
                        Text("1 GB").tag(Int64(1_073_741_824))
                    }
                    .frame(width: 170)
                    if model.scanningBig { ProgressView().controlSize(.small) }
                    Button(S.scan) { Task { await model.scanBig() } }.disabled(model.scanningBig)
                    Button(S.moveToTrash) { model.trashBig() }.buttonStyle(.borderedProminent).disabled(model.selectedBig.isEmpty)
                }
            }
            Picker("", selection: $kind) {
                Text(S.all).tag(BigFile.Kind?.none)
                Text(S.kVideos).tag(BigFile.Kind?.some(.video))
                Text(S.kArchives).tag(BigFile.Kind?.some(.archive))
                Text(S.kDiskImages).tag(BigFile.Kind?.some(.diskImage))
                Text(S.kDocuments).tag(BigFile.Kind?.some(.document))
                Text(S.kOther).tag(BigFile.Kind?.some(.other))
            }
            .pickerStyle(.segmented).labelsHidden().padding(.horizontal, 24).padding(.bottom, 8)
            Table(model.bigFiles.filter { kind == nil || $0.kind == kind }, selection: $model.selectedBig) {
                TableColumn(S.name) { f in
                    HStack {
                        Image(nsImage: NSWorkspace.shared.icon(forFile: f.url.path)).resizable().frame(width: 16, height: 16)
                        Text(f.url.lastPathComponent).lineLimit(1)
                    }
                    .help(f.url.path)
                    .contextMenu { Button(S.revealInFinder) { NSWorkspace.shared.activateFileViewerSelecting([f.url]) } }
                }
                TableColumn(S.size) { f in Text(Bytes.format(f.size)).monospacedDigit() }.width(90)
                TableColumn(S.lastOpened) { f in Text(f.lastAccess.map { $0.formatted(date: .abbreviated, time: .omitted) } ?? "—") }.width(120)
                TableColumn(S.folder) { f in
                    Text(f.url.deletingLastPathComponent().path.replacingOccurrences(of: NSHomeDirectory(), with: "~"))
                        .lineLimit(1).foregroundStyle(.secondary)
                }
            }
            .overlay { if model.bigFiles.isEmpty && !model.scanningBig { Text(S.pressScan).foregroundStyle(.secondary) } }
        }
    }
}

// MARK: - Space Lens

@MainActor
struct SpaceLensView: View {
    @State private var path: [URL] = [FileManager.default.homeDirectoryForCurrentUser]
    @State private var entries: [FolderEntry] = []
    @State private var loading = false

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: S.navSpaceLens, subtitle: S.spaceLensSubtitle) {
                Button(S.chooseFolder) { choose() }
            }
            HStack(spacing: 4) {
                ForEach(Array(path.enumerated()), id: \.offset) { index, url in
                    if index > 0 { Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary) }
                    Button(index == 0 ? url.path.replacingOccurrences(of: NSHomeDirectory(), with: "~") : url.lastPathComponent) {
                        path = Array(path.prefix(index + 1))
                        Task { await load() }
                    }
                    .buttonStyle(.link)
                }
                Spacer()
                if loading { ProgressView().controlSize(.small) }
            }
            .padding(.horizontal, 24).padding(.bottom, 8)
            let total = max(1, entries.reduce(0) { $0 + $1.size })
            List(entries) { entry in
                HStack(spacing: 10) {
                    Image(nsImage: NSWorkspace.shared.icon(forFile: entry.url.path)).resizable().frame(width: 18, height: 18)
                    Text(entry.url.lastPathComponent).lineLimit(1).frame(width: 240, alignment: .leading)
                    GeometryReader { geo in
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color.accentColor.opacity(0.7))
                            .frame(width: max(2, geo.size.width * CGFloat(entry.size) / CGFloat(total)))
                    }
                    .frame(height: 10)
                    Text(Bytes.format(entry.size)).monospacedDigit().frame(width: 80, alignment: .trailing)
                }
                .contentShape(Rectangle())
                .onTapGesture(count: 2) {
                    if entry.isDirectory { path.append(entry.url); Task { await load() } }
                }
                .contextMenu {
                    Button(S.revealInFinder) { NSWorkspace.shared.activateFileViewerSelecting([entry.url]) }
                    Button(S.moveToTrash) {
                        NSWorkspace.shared.recycle([entry.url]) { _, _ in DispatchQueue.main.async { Task { await load() } } }
                    }
                }
            }
            Text(S.spaceLensHint).font(.caption).foregroundStyle(.secondary).padding(8)
        }
        .task { await load() }
    }

    private func load() async {
        guard let folder = path.last else { return }
        loading = true
        entries = await Task.detached(priority: .userInitiated) { SpaceLens.children(of: folder) }.value
        loading = false
    }

    private func choose() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        path = [url]
        Task { await load() }
    }
}

// MARK: - Apps

@MainActor
struct UninstallerView: View {
    @ObservedObject var model: ClairModel
    @State private var search = ""

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: S.navUninstaller, subtitle: S.uninstallerSubtitle) {
                HStack {
                    if model.loadingApps { ProgressView().controlSize(.small) }
                    TextField(S.search, text: $search).textFieldStyle(.roundedBorder).frame(width: 200)
                }
            }
            List(model.apps.filter { search.isEmpty || $0.name.localizedCaseInsensitiveContains(search) }) { app in
                HStack(spacing: 12) {
                    Image(nsImage: app.icon).resizable().frame(width: 32, height: 32)
                    VStack(alignment: .leading) {
                        Text(app.name).font(.headline)
                        Text("\(app.version) · \(app.bundleID)").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    if app.fromAppStore { Text("App Store").font(.caption).foregroundStyle(.secondary) }
                    Text(model.appSizes[app.id].map(Bytes.format) ?? "…").monospacedDigit().frame(width: 80, alignment: .trailing)
                    Button(S.uninstall) { model.uninstall(app) }
                }
                .padding(.vertical, 2)
            }
        }
        .task { if model.apps.isEmpty { await model.loadApps() } }
    }
}

@MainActor
struct LeftoversView: View {
    @ObservedObject var model: ClairModel

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: S.navLeftovers, subtitle: S.leftoversSubtitle) {
                Button(S.scan) { Task { await model.loadApps() } }
            }
            List(model.orphans, id: \.bundleID) { entry in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(entry.bundleID).font(.headline)
                        Text(entry.urls.map { $0.deletingLastPathComponent().lastPathComponent }.joined(separator: " · "))
                            .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer()
                    Button(S.revealInFinder) { NSWorkspace.shared.activateFileViewerSelecting(entry.urls) }
                    Button(S.moveToTrash) { model.removeOrphan(entry.bundleID) }
                }
            }
            .overlay { if model.orphans.isEmpty && !model.loadingApps { Text(S.noLeftovers).foregroundStyle(.secondary) } }
        }
        .task { if model.apps.isEmpty { await model.loadApps() } }
    }
}

@MainActor
struct UpdatesView: View {
    @ObservedObject var model: ClairModel

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: S.navUpdates, subtitle: S.updatesSubtitle) {
                HStack {
                    if model.checkingUpdates { ProgressView().controlSize(.small) }
                    Button(S.checkNow) { Task { await model.checkUpdates() } }.disabled(model.checkingUpdates)
                }
            }
            List(model.updates) { update in
                HStack(spacing: 12) {
                    Image(nsImage: update.app.icon).resizable().frame(width: 32, height: 32)
                    VStack(alignment: .leading) {
                        Text(update.app.name).font(.headline)
                        Text("\(update.app.version) → \(update.latest)").font(.callout).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button(S.openApp) { NSWorkspace.shared.openApplication(at: update.app.url, configuration: NSWorkspace.OpenConfiguration()) }
                    if let link = update.link {
                        Button(update.app.fromAppStore ? "App Store" : S.download) { NSWorkspace.shared.open(link) }
                    }
                }
            }
            .overlay {
                if model.updates.isEmpty && !model.checkingUpdates { Text(S.allUpToDate).foregroundStyle(.secondary) }
            }
            Text(S.updatesHint).font(.caption).foregroundStyle(.secondary).padding(8)
        }
        .task { if model.updates.isEmpty && !model.checkingUpdates { await model.checkUpdates() } }
    }
}

// MARK: - Optimization

@MainActor
struct OptimizationView: View {
    @ObservedObject var model: ClairModel

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: S.navOptimization, subtitle: S.optimizationSubtitle) {
                HStack {
                    Button(S.loginItemsSettings) {
                        if let url = URL(string: "x-apple.systempreferences:com.apple.LoginItems-Settings.extension") { NSWorkspace.shared.open(url) }
                    }
                    Button(S.refresh) { Task { await model.loadOptimization() } }
                }
            }
            List {
                Section(S.launchAgentsHeader) {
                    ForEach(model.launchItems) { item in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.label).lineLimit(1)
                                Text(item.program.isEmpty ? item.url.path : item.program).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                            }
                            Spacer()
                            Text(scope(item.scope)).font(.caption).foregroundStyle(.secondary)
                            if item.canToggle {
                                Toggle("", isOn: Binding(get: { !item.disabled }, set: { _ in Task { await model.toggle(item) } }))
                                    .toggleStyle(.switch).labelsHidden()
                            } else {
                                Button { NSWorkspace.shared.activateFileViewerSelecting([item.url]) } label: { Image(systemName: "magnifyingglass") }
                                    .buttonStyle(.borderless).help(S.revealInFinder)
                            }
                        }
                    }
                }
                Section(S.heavyCPU) { ForEach(model.heavy.cpu) { processRow($0, value: String(format: "%.0f %%", $0.cpu)) } }
                Section(S.heavyMemory) { ForEach(model.heavy.memory) { processRow($0, value: Bytes.format($0.memory)) } }
            }
        }
        .task { await model.loadOptimization() }
    }

    private func scope(_ s: LaunchItem.Scope) -> String {
        switch s {
        case .user: return S.scopeUser
        case .allUsers: return S.scopeAllUsers
        case .system: return S.scopeSystem
        }
    }

    private func processRow(_ p: HeavyProcess, value: String) -> some View {
        HStack {
            if let app = p.app, let icon = app.icon {
                Image(nsImage: icon).resizable().frame(width: 18, height: 18)
            } else {
                Image(systemName: "gearshape").frame(width: 18)
            }
            Text(p.app?.localizedName ?? p.name).lineLimit(1)
            Spacer()
            Text(value).monospacedDigit().foregroundStyle(.secondary)
            if let app = p.app, app.activationPolicy == .regular {
                Button(S.quitApp) { app.terminate(); Task { await model.loadOptimization() } }
            }
        }
    }
}

@MainActor
struct MaintenanceView: View {
    @State private var running: String?
    @State private var done = Set<String>()

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: S.navMaintenance, subtitle: S.maintenanceSubtitle) { EmptyView() }
            List(MaintenanceTask.all) { task in
                HStack(spacing: 12) {
                    Image(systemName: task.symbol).font(.title3).frame(width: 30).foregroundStyle(.tint)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(task.title).font(.headline)
                        Text(task.detail).font(.callout).foregroundStyle(.secondary)
                    }
                    Spacer()
                    if running == task.id { ProgressView().controlSize(.small) }
                    if done.contains(task.id) { Image(systemName: "checkmark.circle.fill").foregroundStyle(.green) }
                    Button(S.run) { run(task) }.disabled(running != nil)
                }
                .padding(.vertical, 4)
            }
            Text(S.adminHint).font(.caption).foregroundStyle(.secondary).padding(8)
        }
    }

    private func run(_ task: MaintenanceTask) {
        running = task.id
        DispatchQueue.main.async {
            if let error = task.run() {
                let alert = NSAlert()
                alert.messageText = S.failed
                alert.informativeText = error
                alert.runModal()
            } else {
                done.insert(task.id)
            }
            running = nil
        }
    }
}

// MARK: - Menu bar

@MainActor
struct MenuBarView: View {
    @ObservedObject var stats: StatsModel
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        let s = stats.stats
        VStack(alignment: .leading, spacing: 12) {
            gauge(S.disk, s.diskUsedFraction, S.diskFree(Bytes.format(s.diskFree)), "internaldrive")
            gauge(S.memory, s.memoryFraction, "\(Bytes.format(s.memoryUsed)) / \(Bytes.format(s.memoryTotal))", "memorychip")
            gauge(S.cpu, s.cpu, "\(Int(s.cpu * 100)) %", "cpu")
            HStack {
                Label(S.trashSize(Bytes.format(s.trash)), systemImage: "trash")
                Spacer()
                Button(S.jTrashEmpty) { emptyTrash() }.disabled(s.trash == 0)
            }
            Divider()
            HStack {
                Button(S.openClair) {
                    NSApp.activate(ignoringOtherApps: true)
                    openWindow(id: "main")
                }
                Spacer()
                Button(S.quit) { NSApp.terminate(nil) }
            }
        }
        .padding(14)
        .frame(width: 300)
    }

    private func gauge(_ title: String, _ fraction: Double, _ detail: String, _ symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Label(title, systemImage: symbol).font(.callout.weight(.medium))
                Spacer()
                Text(detail).font(.caption).monospacedDigit().foregroundStyle(.secondary)
            }
            ProgressView(value: min(1, max(0, fraction)))
                .tint(fraction > 0.9 ? .red : fraction > 0.75 ? .orange : .accentColor)
        }
    }

    private func emptyTrash() {
        let alert = NSAlert()
        alert.messageText = S.emptyTrashConfirm
        alert.informativeText = S.emptyTrashConfirmDetail
        alert.addButton(withTitle: S.jTrashEmpty)
        alert.addButton(withTitle: S.cancel)
        NSApp.activate(ignoringOtherApps: true)
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        let trash = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".Trash")
        for item in (try? FileManager.default.contentsOfDirectory(at: trash, includingPropertiesForKeys: nil)) ?? [] {
            try? FileManager.default.removeItem(at: item)
        }
        stats.refresh()
    }
}

// MARK: - Duplicates

@MainActor
struct DuplicatesView: View {
    @State private var groups: [DuplicateGroup] = []
    @State private var selected = Set<URL>()
    @State private var scanning = false
    @State private var scanned = false

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: S.navDuplicates, subtitle: S.duplicatesSubtitle) {
                HStack {
                    if scanning { ProgressView().controlSize(.small) }
                    Button(S.scan) { scan() }.disabled(scanning)
                    Button(S.trashCopies(selected.count)) { trash() }
                        .buttonStyle(.borderedProminent)
                        .disabled(selected.isEmpty)
                }
            }
            if !groups.isEmpty {
                Text(S.duplicatesFound(groups.count, Bytes.format(groups.reduce(0) { $0 + $1.wasted })))
                    .font(.callout).foregroundStyle(.secondary).padding(.horizontal, 24).padding(.bottom, 6)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            List {
                ForEach(groups) { group in
                    Section("\(Bytes.format(group.size)) × \(group.files.count)") {
                        ForEach(Array(group.files.enumerated()), id: \.element) { index, url in
                            HStack {
                                Toggle("", isOn: Binding(get: { selected.contains(url) }, set: { on in
                                    if on { selected.insert(url) } else { selected.remove(url) }
                                }))
                                .labelsHidden()
                                // Never every copy of a group: one always stays.
                                .disabled(!selected.contains(url) && group.files.filter { selected.contains($0) }.count == group.files.count - 1)
                                Image(nsImage: NSWorkspace.shared.icon(forFile: url.path)).resizable().frame(width: 16, height: 16)
                                VStack(alignment: .leading) {
                                    Text(url.lastPathComponent).lineLimit(1)
                                    Text(url.deletingLastPathComponent().path.replacingOccurrences(of: NSHomeDirectory(), with: "~"))
                                        .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                                }
                                Spacer()
                                if index == 0 { Text(S.oldest).font(.caption).foregroundStyle(.secondary) }
                            }
                            .contextMenu { Button(S.revealInFinder) { NSWorkspace.shared.activateFileViewerSelecting([url]) } }
                        }
                    }
                }
            }
            .overlay {
                if groups.isEmpty && !scanning { Text(scanned ? S.noDuplicates : S.pressScan).foregroundStyle(.secondary) }
            }
        }
    }

    private func scan() {
        scanning = true
        Task {
            let found = await Task.detached(priority: .userInitiated) { DuplicateFinder.groups(DuplicateFinder.candidates()) }.value
            groups = found
            // Every copy but the oldest, ready to go.
            selected = DuplicateFinder.extraCopies(found)
            scanning = false
            scanned = true
        }
    }

    private func trash() {
        let urls = Array(selected)
        let alert = NSAlert()
        alert.messageText = S.trashFilesConfirm(urls.count)
        alert.informativeText = S.trashFirstNote
        alert.addButton(withTitle: S.moveToTrash)
        alert.addButton(withTitle: S.cancel)
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        NSWorkspace.shared.recycle(urls) { done, _ in
            DispatchQueue.main.async {
                let gone = Set(done.keys)
                selected.subtract(gone)
                groups = groups.compactMap { g in
                    let left = g.files.filter { !gone.contains($0) }
                    return left.count > 1 ? DuplicateGroup(size: g.size, files: left) : nil
                }
            }
        }
    }
}
