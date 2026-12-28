/// Everything the island can do to a container. None of them removes anything.
public enum ContainerAction: String, CaseIterable, Sendable {
    case start, stop, restart

    /// The button's name.
    public var title: String {
        switch self {
        case .start: "Arrancar"
        case .stop: "Parar"
        case .restart: "Reiniciar"
        }
    }

    /// While it runs.
    public var progress: String {
        switch self {
        case .start: "a arrancar…"
        case .stop: "a parar…"
        case .restart: "a reiniciar…"
        }
    }
}
