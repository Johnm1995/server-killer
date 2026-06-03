import Foundation

struct ProcessScanner: Sendable {
    private let lsofPath = "/usr/sbin/lsof"
    private let psPath = "/bin/ps"
    private let currentUser = NSUserName()
    private let commonDevPorts: Set<Int> = [
        1024, 1313, 1900, 3000, 3001, 3002, 3333, 4000, 4200, 4321,
        5000, 5001, 5173, 5174, 6006, 7000, 8000, 8001, 8080, 8081,
        8888, 9000, 9292, 9293, 9999
    ]
    private let devProcessHints = [
        "node", "npm", "pnpm", "yarn", "bun", "deno", "vite", "next",
        "python", "python3", "ruby", "rails", "puma", "java", "gradle",
        "mvn", "go", "air", "cargo", "rust", "php", "artisan", "dotnet",
        "uvicorn", "gunicorn", "flask", "django"
    ]

    func scan() async throws -> [ServerProcess] {
        try await Task.detached(priority: .userInitiated) {
            try scanSynchronously()
        }.value
    }

    private func scanSynchronously() throws -> [ServerProcess] {
        let output = try run(lsofPath, arguments: ["-nP", "-iTCP", "-sTCP:LISTEN", "-F", "pcLn"])
        let entries = parseLsof(output)
        let now = Date()
        var servers: [ServerProcess] = []

        for entry in entries {
            guard entry.pid > 0 else { continue }
            guard entry.user == currentUser else { continue }
            guard !entry.processName.localizedCaseInsensitiveContains("ServerKiller") else { continue }

            let ports = Array(Set(entry.ports.filter { $0 >= 1024 })).sorted()
            guard !ports.isEmpty else { continue }

            let command = (try? run(psPath, arguments: ["-p", String(entry.pid), "-o", "command="]))
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) } ?? ""

            guard isLikelyDevServer(processName: entry.processName, command: command, ports: ports) else {
                continue
            }

            servers.append(
                ServerProcess(
                    pid: entry.pid,
                    processName: entry.processName,
                    user: entry.user,
                    command: command,
                    ports: ports,
                    lastSeen: now
                )
            )
        }

        return servers.sorted {
            ($0.ports.first ?? Int.max, $0.processName.localizedLowercase) <
                ($1.ports.first ?? Int.max, $1.processName.localizedLowercase)
        }
    }

    private func run(_ launchPath: String, arguments: [String]) throws -> String {
        let process = Process()
        let outputPipe = Pipe()
        let errorPipe = Pipe()

        process.executableURL = URL(fileURLWithPath: launchPath)
        process.arguments = arguments
        process.standardOutput = outputPipe
        process.standardError = errorPipe

        try process.run()
        process.waitUntilExit()

        let outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
        let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()

        if process.terminationStatus != 0 {
            let output = String(data: outputData, encoding: .utf8) ?? ""
            let message = String(data: errorData, encoding: .utf8) ?? ""
            if output.isEmpty && message.isEmpty {
                return ""
            }
            throw ProcessScannerError.commandFailed(message.trimmingCharacters(in: .whitespacesAndNewlines))
        }

        return String(data: outputData, encoding: .utf8) ?? ""
    }

    private func parseLsof(_ output: String) -> [LsofEntry] {
        var entries: [LsofEntry] = []
        var current: LsofEntry?

        for line in output.split(separator: "\n", omittingEmptySubsequences: true) {
            guard let field = line.first else { continue }
            let value = String(line.dropFirst())

            switch field {
            case "p":
                if let current {
                    entries.append(current)
                }
                current = LsofEntry(pid: Int32(value) ?? 0)
            case "c":
                current?.processName = value
            case "L":
                current?.user = value
            case "n":
                if let port = extractPort(from: value) {
                    current?.ports.append(port)
                }
            default:
                continue
            }
        }

        if let current {
            entries.append(current)
        }

        return entries
    }

    private func extractPort(from value: String) -> Int? {
        guard let colonRange = value.range(of: ":", options: .backwards) else { return nil }

        let suffix = value[colonRange.upperBound...]
        let digits = suffix.prefix { $0.isNumber }
        return Int(digits)
    }

    private func isLikelyDevServer(processName: String, command: String, ports: [Int]) -> Bool {
        let haystack = "\(processName) \(command)".localizedLowercase
        let hasProcessHint = devProcessHints.contains { haystack.contains($0) }
        let hasPortHint = ports.contains { port in
            commonDevPorts.contains(port) || (3000...9999).contains(port)
        }

        return hasProcessHint || hasPortHint
    }
}

enum ProcessScannerError: LocalizedError {
    case commandFailed(String)

    var errorDescription: String? {
        switch self {
        case .commandFailed(let message):
            return message.isEmpty ? "Unable to scan listening processes." : message
        }
    }
}

private struct LsofEntry {
    let pid: Int32
    var processName = ""
    var user = ""
    var ports: [Int] = []
}
