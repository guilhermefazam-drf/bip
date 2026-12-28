/// An app with all of its processes, or the loose processes of one name: a row of the memory card.
public struct MemoryApp: Identifiable, Equatable, Sendable {
    /// What the card may not do to it.
    public enum Protection: Sendable { case none, pause, all }
    public enum Tone: Sendable { case calm, busy, heavy, paused }

    /// The bundle's path, or the name for loose processes.
    public let id: String
    public let name: String
    /// nil for loose processes, which have no «Sair» to ask for.
    public let bundlePath: String?
    /// The app's own process first, its helpers after.
    public let processes: [ProcessIdentity]
    public let footprint: UInt64
    /// Percentage of one core since the last reading; nil until there are two.
    public let cpu: Double?
    public let pausedCount: Int
    public let protection: Protection

    public init(
        id: String, name: String, bundlePath: String?, processes: [ProcessIdentity], footprint: UInt64, cpu: Double?, pausedCount: Int,
        protection: Protection
    ) {
        self.id = id
        self.name = name
        self.bundlePath = bundlePath
        self.processes = processes
        self.footprint = footprint
        self.cpu = cpu
        self.pausedCount = pausedCount
        self.protection = protection
    }

    /// From this much of a core the dot turns amber.
    static let busyCPU = 50.0
    /// A whole core: the dot turns red, and the app shows whatever its memory.
    static let heavyCPU = 100.0

    public var title: String { bundlePath == nil && processes.count > 1 ? "\(name) · \(processes.count)" : name }
    public var isPaused: Bool { pausedCount > 0 }

    /// In the place of the CPU, so it has to be as short; the play button and the empty dot say the rest.
    public var pausedText: String? {
        guard isPaused else { return nil }
        return pausedCount == processes.count ? "pausado" : "\(pausedCount) de \(processes.count)"
    }

    public var tone: Tone {
        if isPaused { return .paused }
        guard let cpu else { return .calm }
        return cpu >= Self.heavyCPU ? .heavy : cpu >= Self.busyCPU ? .busy : .calm
    }

    public var actions: [MemoryAction] {
        switch protection {
        case .all: []
        case .pause: isPaused ? [.resume, .close] : [.close]
        case .none: [isPaused ? .resume : .pause, .close]
        }
    }

    /// The containers live inside these apps, and stop with them.
    public var holdsContainers: Bool { ["OrbStack", "Docker", "Docker Desktop", "Rancher Desktop", "Podman Desktop"].contains(name) }

    /// What the row asks before it acts; nil when it just acts.
    public func question(for action: MemoryAction) -> String? {
        switch action {
        case .resume: nil
        case .pause: holdsContainers ? "Pausar containers?" : nil
        case .close:
            if holdsContainers {
                "Fechar containers?"
            } else if bundlePath == nil, processes.count > 1 {
                "Fechar \(processes.count)?"
            } else {
                "Fechar?"
            }
        }
    }
}
