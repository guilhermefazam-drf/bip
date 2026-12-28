import Foundation

/// The app that runs the containers behind `docker`.
public enum ContainerRuntime: Equatable, Sendable {
    case orbStack, dockerDesktop, rancherDesktop, podman, colima
    case unknown

    public var title: String {
        switch self {
        case .orbStack: "OrbStack"
        case .dockerDesktop: "Docker Desktop"
        case .rancherDesktop: "Rancher Desktop"
        case .podman: "Podman Desktop"
        case .colima: "Colima"
        case .unknown: "Docker"
        }
    }

    /// The app to open; nil when there is none.
    public var bundleID: String? {
        switch self {
        case .orbStack: "dev.kdrag0n.MacVirt"
        case .dockerDesktop: "com.docker.docker"
        case .rancherDesktop: "io.rancherdesktop.app"
        case .podman: "io.podmandesktop.PodmanDesktop"
        case .colima, .unknown: nil
        }
    }

    /// The command that starts it, for the ones without an app.
    public var startCommand: String? { self == .colima ? "colima start" : nil }

    /// The one in use: the user's choice, else the active context in Docker's own settings (`~/.docker/config.json`), else
    /// the app `docker` came from.
    static func current(choice: ContainerRuntimeChoice, config: Data?, cli: String) -> ContainerRuntime {
        struct Config: Decodable { let currentContext: String? }
        if let chosen = choice.runtime { return chosen }
        let context = config.flatMap { try? JSONDecoder().decode(Config.self, from: $0) }?.currentContext ?? "default"
        switch context {
        case "default": return detect(message: "", cli: cli)
        case "orbstack": return .orbStack
        case "desktop-linux": return .dockerDesktop
        case "rancher-desktop": return .rancherDesktop
        default: return context == "colima" || context.hasPrefix("colima-") ? .colima : .unknown
        }
    }

    /// Which one is stopped: the error names its socket; the shared `/var/run/docker.sock` belongs to nobody, and then
    /// the app that `docker` came from (`cli`, with its links resolved) decides.
    static func detect(message: String, cli: String) -> ContainerRuntime {
        let sockets: [(String, ContainerRuntime)] = [
            ("/.orbstack/", .orbStack), ("/.docker/run/", .dockerDesktop), ("/.colima/", .colima), ("/.rd/", .rancherDesktop),
            ("podman", .podman),
        ]
        if let match = sockets.first(where: { message.contains($0.0) }) { return match.1 }
        if cli.contains("/OrbStack.app/") { return .orbStack }
        if cli.contains("/Docker.app/") { return .dockerDesktop }
        return .unknown
    }
}
