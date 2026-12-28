/// What a row of the memory card can do to its app.
public enum MemoryAction: Sendable {
    case pause, resume, close

    public var title: String {
        switch self {
        case .pause: "Pausar"
        case .resume: "Retomar"
        case .close: "Fechar"
        }
    }

    public var progress: String {
        switch self {
        case .pause: "a pausar…"
        case .resume: "a retomar…"
        case .close: "a fechar…"
        }
    }
}
