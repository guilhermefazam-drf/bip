/// Which app the «Containers» card reads and opens (Definições → Containers).
public enum ContainerRuntimeChoice: String, CaseIterable, Sendable {
    /// Whatever `docker` uses in the terminal.
    case automatic
    case orbStack
    case dockerDesktop

    public init(stored: String?) { self = stored.flatMap(Self.init(rawValue:)) ?? .automatic }

    public var title: String { runtime?.title ?? "Automático" }

    public var runtime: ContainerRuntime? {
        switch self {
        case .automatic: nil
        case .orbStack: .orbStack
        case .dockerDesktop: .dockerDesktop
        }
    }

    /// The `docker` context each app creates for itself.
    var context: String? {
        switch self {
        case .automatic: nil
        case .orbStack: "orbstack"
        case .dockerDesktop: "desktop-linux"
        }
    }
}
