import AppKit
import SwiftUI

@main
struct ClairApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var stats = StatsModel()
    @AppStorage("showMenuBar") private var showMenuBar = true

    var body: some Scene {
        Window("Clair", id: "main") {
            MainView()
        }
        .commands {
            CommandGroup(after: .appInfo) {
                if Updater.isConfigured {
                    Button(S.checkUpdates) { Updater.checkNow() }
                }
            }
        }

        MenuBarExtra(isInserted: $showMenuBar) {
            MenuBarView(stats: stats)
        } label: {
            Image(systemName: "sparkles")
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView()
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        Updater.startAutomaticChecks()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        !UserDefaults.standard.bool(forKey: "showMenuBar") && UserDefaults.standard.object(forKey: "showMenuBar") != nil
    }
}

@MainActor
struct SettingsView: View {
    @ObservedObject private var prefs = Prefs.shared
    @AppStorage("showMenuBar") private var showMenuBar = true
    @State private var launchAtLogin = LoginItem.isEnabled

    var body: some View {
        Form {
            Toggle(S.launchAtLogin, isOn: $launchAtLogin)
                .onChange(of: launchAtLogin) { _, on in LoginItem.set(on) }
            Toggle(S.showMenuBar, isOn: $showMenuBar)
            Toggle(S.deleteCachesDirectly, isOn: $prefs.deleteCachesDirectly)
            Text(S.trashFirstNote).font(.callout).foregroundStyle(.secondary)
            Section {
                Button(S.fullDiskAccess) {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") {
                        NSWorkspace.shared.open(url)
                    }
                }
                Text(S.fullDiskHint).font(.callout).foregroundStyle(.secondary)
            }
            Section {
                if Updater.isConfigured {
                    Toggle(S.autoUpdates, isOn: $prefs.autoCheckUpdates)
                }
                LabeledContent(S.version, value: Updater.currentVersion)
                Link(S.sourceCode, destination: URL(string: "https://github.com/Lightmaster00/clair")!)
            }
        }
        .formStyle(.grouped)
        .frame(width: 480, height: 420)
    }
}
