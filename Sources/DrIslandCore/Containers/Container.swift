/// One Docker container, as the «Containers» card shows it. It holds nothing that changes by itself (such as the uptime),
/// so two readings with no news are equal and the island is not redrawn.
public struct Container: Equatable, Identifiable, Sendable {
    public enum State: String, Sendable {
        case created, running, paused, restarting, removing, exited, dead
        case unknown
    }

    /// Docker's own check, for the images that have one.
    public enum Health: Sendable { case none, starting, healthy, unhealthy }

    public let id: String
    public let name: String
    /// The Compose project and service; nil for a container started by hand.
    public let project: String?
    public let service: String?
    public var state: State
    public var health: Health
    /// How it ended, when it did.
    public var exitCode: Int?
    /// The ports published on this Mac (TCP).
    public let ports: [Int]
    /// It runs once and ends (a migration): another service of the project waits for it to complete.
    public let isJob: Bool

    public init(
        id: String, name: String, project: String? = nil, service: String? = nil, state: State, health: Health = .none,
        exitCode: Int? = nil,
        ports: [Int] = [], isJob: Bool = false
    ) {
        self.id = id
        self.name = name
        self.project = project
        self.service = service
        self.state = state
        self.health = health
        self.exitCode = exitCode
        self.ports = ports
        self.isJob = isJob
    }

    /// The project's row already says the project, so its containers go by their service.
    public var title: String { service ?? name }

    /// Holding resources: running, or on its way there.
    public var isActive: Bool { [.running, .paused, .restarting].contains(state) }

    /// A job that did what it had to do: it is not «stopped».
    public var isFinishedJob: Bool { isJob && state == .exited && exitCode == 0 }

    public var tone: ContainerTone {
        switch state {
        case .running:
            switch health {
            case .none, .healthy: .running
            case .starting: .attention
            case .unhealthy: .failing
            }
        case .paused, .restarting: .attention
        case .created, .removing, .exited, .dead, .unknown: .stopped
        }
    }

    /// What can be done to it now, in the order of the buttons.
    public var actions: [ContainerAction] {
        switch state {
        case .running, .paused, .restarting: [.restart, .stop]
        case .created, .exited: [.start]
        case .removing, .dead, .unknown: []
        }
    }
}
