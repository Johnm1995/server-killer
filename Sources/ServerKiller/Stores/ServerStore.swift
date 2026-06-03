import Foundation

@MainActor
final class ServerStore: ObservableObject {
    @Published private(set) var servers: [ServerProcess] = []
    @Published var isRefreshing = false
    @Published var errorMessage: String?
    @Published var lastUpdated: Date?

    private let scanner = ProcessScanner()
    private let terminator = ServerTerminator()

    var menuBarSystemImage: String {
        "bolt.fill"
    }

    func refresh() async {
        isRefreshing = true
        defer { isRefreshing = false }

        do {
            let scanned = try await scanner.scan()
            servers = scanned
            lastUpdated = Date()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func killAll() async {
        await kill(servers)
    }

    func kill(_ server: ServerProcess) async {
        await kill([server])
    }

    private func kill(_ targets: [ServerProcess]) async {
        guard !targets.isEmpty else { return }

        let failures = terminator.terminate(targets)
        if failures.isEmpty {
            errorMessage = nil
        } else {
            errorMessage = failures
                .map { "\($0.server.processName) (\($0.server.pid)): \($0.message)" }
                .joined(separator: "\n")
        }

        try? await Task.sleep(for: .milliseconds(350))
        await refresh()
    }
}
