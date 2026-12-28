/// Why the sessions could not be read. It never carries what the command printed, which may have their names.
public enum SessionsError: Error, Hashable, Sendable {
    /// There is no `claude` on this Mac.
    case notInstalled
    /// This version of Claude Code does not list its sessions, or lists them in a way this app does not know.
    case unsupported
    case timedOut
    case failed(code: Int32)

    /// For the error log.
    public var message: String {
        switch self {
        case .notInstalled: "Claude Code não encontrado"
        case .unsupported: "Esta versão do Claude Code não diz o estado das sessões"
        case .timedOut: "O Claude Code não respondeu a tempo"
        case .failed(let code): "O Claude Code terminou com código \(code)"
        }
    }
}
