import AppKit
import AppShellUpdates
import LogKit
import SwiftUI

@main
struct OutpostApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var model = AppModel(log: Store.log)

    var body: some Scene {
        Window("Outpost", id: "main") {
            ContentView()
                .environment(model)
                .whatsNew(app: "Outpost", repository: "matguitarist/Outpost")
                .themed()
                .overlay { if GridOverlay.enabled { GridOverlay() } }
                .frame(minWidth: 720, minHeight: 480)
        }
        .defaultSize(width: 900, height: 600)
        .windowToolbarStyle(.unified)
        .commands {
            SidebarCommands()
            CommandGroup(replacing: .newItem) {}
            PageCommands(pages: SidebarItem.allCases, title: \.title) { model.sidebar = $0 }
            StandardCommands(app: "Outpost", repository: "matguitarist/Outpost",
                             updates: AppUpdates(isAvailable: AppUpdater.shared.isAvailable) { AppUpdater.shared.checkForUpdates() },
                             log: .page { model.sidebar = .log })
        }

        MenuBarExtra("Outpost", systemImage: "server.rack") {
            MenuBarView()
                .environment(model)
                .themed()
                .frame(width: 320, height: 380)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView()
                .environment(model)
                .themed()
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate()
        _ = AppUpdater.shared
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        SelfTest.requested || ProcessInfo.processInfo.environment["APP_SNAPSHOT"] != nil
    }

    func applicationWillTerminate(_ notification: Notification) {
        if SelfTest.requested { exit(SelfTest.exitCode) }
    }
}

enum Store {
    static var isOverridden: Bool {
        !(ProcessInfo.processInfo.environment["APP_STORE"] ?? "").isEmpty
    }

    static var folder: URL {
        let dir = URL.applicationSupportDirectory.appending(path: "Outpost", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    static var url: URL {
        if let path = ProcessInfo.processInfo.environment["APP_STORE"], !path.isEmpty {
            return URL(fileURLWithPath: path)
        }
        return folder.appending(path: "outpost.json")
    }

    static var logURL: URL {
        isOverridden
            ? url.deletingPathExtension().appendingPathExtension("log")
            : LogStore.defaultFileURL(app: "Outpost")
    }

    static let log = LogStore(fileURL: logURL)
}
