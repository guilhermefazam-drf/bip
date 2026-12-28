import Foundation

/// The containers of one Compose project, or the ones that belong to none.
public struct ContainerProject: Equatable, Identifiable, Sendable {
    /// Of the containers outside Compose.
    public static let looseName = "Outros"

    /// nil for the containers outside Compose.
    public let project: String?
    public let containers: [Container]

    public var id: String { project.map { "p:\($0)" } ?? "loose" }
    public var name: String { project ?? Self.looseName }
    /// What an action on the whole row applies to; the loose containers have nothing in common to act on.
    public var target: ContainerTarget? { project.map(ContainerTarget.project) }

    /// The containers that should be running: without the jobs that already ended well (unless there is nothing else).
    private var expected: [Container] {
        let lasting = containers.filter { !$0.isFinishedJob }
        return lasting.isEmpty ? containers : lasting
    }
    public var running: Int { containers.count(where: \.isActive) }
    public var total: Int { expected.count }
    public var isActive: Bool { running > 0 }

    public var tone: ContainerTone {
        guard isActive else { return .stopped }
        let worst = containers.map(\.tone).max() ?? .stopped
        return running < total ? max(worst, .attention) : worst
    }

    public var actions: [ContainerAction] {
        guard project != nil else { return [] }
        if !isActive { return [.start] }
        return running < total ? [.start, .stop] : [.restart, .stop]
    }

    /// The projects with something running first, then the stopped ones; by name, with the loose containers last.
    public static func group(_ containers: [Container]) -> [ContainerProject] {
        Dictionary(grouping: containers, by: \.project)
            .map { ContainerProject(project: $0, containers: $1.sorted { ascending($0.title, $1.title, $0.id, $1.id) }) }
            .sorted { a, b in
                if a.isActive != b.isActive { return a.isActive }
                if (a.project == nil) != (b.project == nil) { return b.project == nil }
                return ascending(a.name, b.name, a.id, b.id)
            }
    }

    /// Finder's order; `tieA` and `tieB` keep two equal names from swapping places between readings.
    private static func ascending(_ a: String, _ b: String, _ tieA: String, _ tieB: String) -> Bool {
        let order = a.localizedStandardCompare(b)
        return order == .orderedSame ? tieA < tieB : order == .orderedAscending
    }
}
