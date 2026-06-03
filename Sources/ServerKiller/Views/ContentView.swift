import SwiftUI

struct ContentView: View {
    @ObservedObject var store: ServerStore

    var body: some View {
        VStack(spacing: 0) {
            HeaderView(store: store)
            Divider()

            if store.servers.isEmpty {
                EmptyServersView(isRefreshing: store.isRefreshing)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ServerListView(store: store)
            }

            if let errorMessage = store.errorMessage {
                Divider()
                ErrorBar(message: errorMessage)
            }
        }
        .toolbar {
            ToolbarItemGroup {
                Button {
                    Task { await store.refresh() }
                } label: {
                    Label("Refresh", systemImage: "arrow.clockwise")
                }
                .disabled(store.isRefreshing)

                Button(role: .destructive) {
                    guard KillConfirmation.confirmAll(servers: store.servers) else { return }
                    Task { await store.killAll() }
                } label: {
                    Label("Kill All", systemImage: "xmark.circle")
                }
                .disabled(store.servers.isEmpty)
            }
        }
    }
}

private struct HeaderView: View {
    @ObservedObject var store: ServerStore

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: store.servers.isEmpty ? "bolt.circle" : "bolt.circle.fill")
                .font(.system(size: 32, weight: .semibold))
                .foregroundStyle(.secondary)
                .symbolRenderingMode(.monochrome)

            VStack(alignment: .leading, spacing: 3) {
                Text("Server Killer")
                    .font(.title2.weight(.semibold))
                Text(statusText)
                    .foregroundStyle(.secondary)
                    .font(.callout)
            }

            Spacer()

            if store.isRefreshing {
                ProgressView()
                    .controlSize(.small)
            }
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 18)
        .background(.regularMaterial)
    }

    private var statusText: String {
        let count = store.servers.count
        let noun = count == 1 ? "Dev Server" : "Dev Servers"

        if let lastUpdated = store.lastUpdated {
            return "\(count) \(noun) Running • Updated at \(Formatters.time.string(from: lastUpdated))"
        }

        return "\(count) \(noun) Running"
    }
}

private struct ServerListView: View {
    @ObservedObject var store: ServerStore

    var body: some View {
        VStack(spacing: 0) {
            ServerListHeader()
            Divider()

            List(store.servers) { server in
                ServerRowView(server: server) {
                    guard KillConfirmation.confirm(server: server) else { return }
                    Task { await store.kill(server) }
                }
                .listRowInsets(EdgeInsets(top: 8, leading: 14, bottom: 8, trailing: 14))
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
        }
        .background(.background)
    }
}

private struct ServerListHeader: View {
    var body: some View {
        HStack(spacing: 16) {
            Text("Server")
                .frame(maxWidth: .infinity, alignment: .leading)
            Text("Port")
                .frame(width: 88, alignment: .leading)
            Text("PID")
                .frame(width: 82, alignment: .leading)
            Text("Status")
                .frame(width: 118, alignment: .leading)
            Color.clear
                .frame(width: 34, height: 1)
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(.secondary)
        .padding(.horizontal, 22)
        .padding(.vertical, 10)
        .background(.bar)
    }
}

private struct ServerRowView: View {
    let server: ServerProcess
    let onKill: () -> Void

    var body: some View {
        HStack(spacing: 16) {
            HStack(spacing: 12) {
                Image(systemName: "server.rack")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.primary)
                    .frame(width: 24)

                VStack(alignment: .leading, spacing: 3) {
                    Text(server.processName)
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(server.displayName)
                        .font(.callout)
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Text(server.portSummary)
                .font(.callout.weight(.medium).monospacedDigit())
                .frame(width: 88, alignment: .leading)

            Text(String(server.pid))
                .font(.callout.monospacedDigit())
                .foregroundStyle(.primary)
                .frame(width: 82, alignment: .leading)

            Label("Running", systemImage: "checkmark.circle.fill")
                .font(.callout.weight(.medium))
                .foregroundStyle(.green)
                .labelStyle(.titleAndIcon)
                .frame(width: 118, alignment: .leading)

            Button(action: onKill) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .symbolRenderingMode(.monochrome)
                    .foregroundStyle(.primary)
            }
            .buttonStyle(.borderless)
            .labelStyle(.iconOnly)
            .controlSize(.small)
            .help("Kill This Server")
                .frame(width: 34, height: 34)
        }
        .frame(minHeight: 62)
    }
}

private struct EmptyServersView: View {
    let isRefreshing: Bool

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: isRefreshing ? "arrow.clockwise.circle" : "checkmark.circle")
                .font(.system(size: 48, weight: .regular))
                .foregroundStyle(.secondary)
                .symbolRenderingMode(.monochrome)

            Text(isRefreshing ? "Looking for Dev Servers..." : "No Dev Servers Running")
                .font(.title3.weight(.medium))
            Text("Common local development servers will appear here when they are running.")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .padding(24)
    }
}

private struct ErrorBar: View {
    let message: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.secondary)
            Text(message)
                .lineLimit(2)
                .font(.callout)
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.thinMaterial)
    }
}
