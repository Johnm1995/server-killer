import AppKit
import SwiftUI

struct MenuBarContentView: View {
    @ObservedObject var store: ServerStore
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading) {
            if store.servers.isEmpty {
                Label("No Dev Servers", systemImage: "checkmark.circle")
                    .foregroundStyle(.secondary)
            } else {
                Label("\(store.servers.count) \(store.servers.count == 1 ? "Dev Server" : "Dev Servers") Running", systemImage: "bolt.fill")
                    .font(.headline)

                Divider()

                ForEach(store.servers.prefix(6)) { server in
                    Button(role: .destructive) {
                        confirmAndKill(server)
                    } label: {
                        Label(server.shortMenuTitle, systemImage: "xmark.circle")
                    }
                }

                if store.servers.count > 6 {
                    Label("+ \(store.servers.count - 6) More", systemImage: "ellipsis.circle")
                        .foregroundStyle(.secondary)
                }
            }

            Divider()

            Button {
                Task { await store.refresh() }
            } label: {
                Label("Refresh", systemImage: "arrow.clockwise")
            }

            Button {
                openWindow(id: "main")
                NSApp.activate(ignoringOtherApps: true)
            } label: {
                Label("Open Server Killer", systemImage: "macwindow")
            }

            Button(role: .destructive) {
                confirmAndKillAll()
            } label: {
                Label("Kill All", systemImage: "xmark.circle")
            }
            .disabled(store.servers.isEmpty)

            Divider()

            Button {
                NSApplication.shared.terminate(nil)
            } label: {
                Label("Quit", systemImage: "power")
            }
        }
        .frame(width: 260, alignment: .leading)
        .task {
            await store.refresh()
        }
    }

    private func confirmAndKill(_ server: ServerProcess) {
        guard KillConfirmation.confirm(server: server) else { return }

        Task {
            await store.kill(server)
        }
    }

    private func confirmAndKillAll() {
        guard KillConfirmation.confirmAll(servers: store.servers) else { return }

        Task {
            await store.killAll()
        }
    }
}
