import Foundation

struct ServerProcess: Identifiable, Hashable {
    let pid: Int32
    let processName: String
    let user: String
    let command: String
    let ports: [Int]
    let lastSeen: Date

    var id: Int32 { pid }

    var portSummary: String {
        ports.map(String.init).joined(separator: ", ")
    }

    var displayName: String {
        if command.isEmpty {
            processName
        } else {
            command
        }
    }

    var shortMenuTitle: String {
        let base = "\(processName) :\(ports.first ?? 0)"
        if base.count <= 30 {
            return base
        }
        return String(base.prefix(27)) + "..."
    }
}
