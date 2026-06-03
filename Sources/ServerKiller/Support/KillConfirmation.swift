import AppKit

@MainActor
enum KillConfirmation {
    static func confirm(server: ServerProcess) -> Bool {
        let alert = NSAlert()
        alert.messageText = "Kill This Server?"
        alert.informativeText = """
        Server Killer will kill this server:

        \(details(for: server))
        """
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Kill Server")
        alert.addButton(withTitle: "Cancel")

        return alert.runModal() == .alertFirstButtonReturn
    }

    static func confirmAll(servers: [ServerProcess]) -> Bool {
        guard !servers.isEmpty else { return false }

        let title = servers.count == 1 ? "Kill This Dev Server?" : "Kill All Dev Servers?"
        let intro = servers.count == 1 ? "Server Killer will kill this server:" : "Server Killer will kill these servers:"
        let processList = servers.map { details(for: $0) }.joined(separator: "\n\n")
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = """
        \(intro)

        \(processList)
        """
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Kill All")
        alert.addButton(withTitle: "Cancel")

        return alert.runModal() == .alertFirstButtonReturn
    }

    private static func details(for server: ServerProcess) -> String {
        """
        Process: \(server.processName)
        Port: \(server.portSummary)
        """
    }
}
