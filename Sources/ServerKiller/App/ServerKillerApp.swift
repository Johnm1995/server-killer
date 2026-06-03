import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var lastMenuPrune = Date.distantPast

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        pruneDefaultMenus()
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        pruneDefaultMenus()
    }

    func applicationDidUpdate(_ notification: Notification) {
        guard Date().timeIntervalSince(lastMenuPrune) > 0.25 else { return }
        pruneDefaultMenus()
    }

    private func pruneDefaultMenus() {
        lastMenuPrune = Date()

        let hiddenMenuTitles: Set<String> = ["Edit", "View", "Window", "Help"]
        NSApp.mainMenu?.items.removeAll { item in
            hiddenMenuTitles.contains(item.title)
        }
    }
}

@main
struct ServerKillerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var store = ServerStore()

    var body: some Scene {
        WindowGroup("Server Killer", id: "main") {
            ContentView(store: store)
                .frame(minWidth: 760, minHeight: 460)
                .task {
                    await store.refresh()
                }
        }
        .commands {
            CommandGroup(replacing: .newItem) {}

            CommandMenu("Servers") {
                Button("Refresh") {
                    Task { await store.refresh() }
                }
                .keyboardShortcut("r", modifiers: [.command])

                Button("Kill All") {
                    guard KillConfirmation.confirmAll(servers: store.servers) else { return }
                    Task { await store.killAll() }
                }
                .keyboardShortcut("k", modifiers: [.command, .shift])
                .disabled(store.servers.isEmpty)
            }
        }

        MenuBarExtra {
            MenuBarContentView(store: store)
        } label: {
            Image(systemName: store.menuBarSystemImage)
                .resizable()
                .scaledToFit()
                .frame(width: 24, height: 24)
                .symbolRenderingMode(.hierarchical)
                .accessibilityLabel("Server Killer")
        }
    }
}
