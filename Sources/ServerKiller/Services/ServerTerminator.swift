import Darwin
import Foundation

struct ServerTerminator {
    func terminate(_ server: ServerProcess) throws {
        try terminate(pid: server.pid)
    }

    func terminate(_ servers: [ServerProcess]) -> [ServerTerminationFailure] {
        servers.compactMap { server in
            do {
                try terminate(server)
                return nil
            } catch {
                return ServerTerminationFailure(server: server, message: error.localizedDescription)
            }
        }
    }

    private func terminate(pid: Int32) throws {
        let result = kill(pid, SIGTERM)
        if result != 0 {
            throw ServerTerminatorError.failed(errno)
        }
    }
}

struct ServerTerminationFailure: Identifiable {
    var id: Int32 { server.pid }
    let server: ServerProcess
    let message: String
}

enum ServerTerminatorError: LocalizedError {
    case failed(Int32)

    var errorDescription: String? {
        switch self {
        case .failed(let code):
            return String(cString: strerror(code))
        }
    }
}
