/// The colour of a container's or project's dot, from quiet to loud.
public enum ContainerTone: Int, Comparable, Sendable {
    case stopped, running
    /// Starting, restarting, paused or, for a project, only partly running.
    case attention
    /// Running, but its health check fails.
    case failing

    public static func < (a: ContainerTone, b: ContainerTone) -> Bool { a.rawValue < b.rawValue }

    /// For tips and VoiceOver.
    public var spoken: String {
        switch self {
        case .stopped: "parado"
        case .running: "ativo"
        case .attention: "a arrancar ou só em parte ativo"
        case .failing: "com problemas"
        }
    }
}
