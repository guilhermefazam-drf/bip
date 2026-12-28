import Foundation

/// Reads the answer of `docker ps --format`.
public enum ContainerParser {
    /// One line per container, its fields separated by tabs. Only what is read: asking for everything (`json`) or for
    /// `.Size` makes Docker measure each container's disk. The health comes inside the status, because older versions
    /// have no field for it.
    public static let format = [
        "{{.ID}}", "{{.Names}}", "{{.State}}", "{{.Status}}", label("project"), label("service"), label("oneoff"), label("depends_on"),
        "{{.Ports}}",
    ].joined(separator: "\t")

    private static func label(_ name: String) -> String { "{{.Label \"com.docker.compose.\(name)\"}}" }

    private struct Line {
        let id, name, state, status, project, service, oneOff, dependsOn, ports: String

        init?(_ text: Substring) {
            let fields = text.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
            guard fields.count == 9, !fields[0].isEmpty else { return nil }
            (id, name, state, status) = (fields[0], fields[1], fields[2], fields[3])
            (project, service, oneOff, dependsOn, ports) = (fields[4], fields[5], fields[6], fields[7], fields[8])
        }
    }

    private struct Service: Hashable {
        let project, name: String
    }

    public static func parse(_ text: String) -> [Container] {
        let lines = text.split(whereSeparator: \.isNewline).compactMap(Line.init)
        let jobs = Set(lines.flatMap { line in completed(line.dependsOn).map { Service(project: line.project, name: $0) } })
        return lines.compactMap { line in
            let state = Container.State(rawValue: line.state) ?? .unknown
            let container = Container(
                id: line.id, name: line.name, project: line.project.nonEmpty, service: line.service.nonEmpty, state: state,
                health: health(line.status), exitCode: exitCode(line.status), ports: ports(line.ports),
                isJob: jobs.contains(Service(project: line.project, name: line.service)))
            // What `docker compose run` leaves behind is not a service of the project.
            return line.oneOff == "True" && !container.isActive ? nil : container
        }
    }

    /// The services a `depends_on` label («db:service_healthy:false,migrate:service_completed_successfully:false») waits to end.
    private static func completed(_ dependsOn: String) -> [String] {
        dependsOn.split(separator: ",").compactMap { entry in
            let parts = entry.split(separator: ":")
            return parts.count >= 2 && parts[1] == "service_completed_successfully" ? String(parts[0]) : nil
        }
    }

    private static func health(_ status: String) -> Container.Health {
        if status.contains("(unhealthy)") { return .unhealthy }
        if status.contains("(healthy)") { return .healthy }
        return status.contains("(health: starting)") ? .starting : .none
    }

    private static func exitCode(_ status: String) -> Int? {
        guard let match = status.firstMatch(of: #/^Exited \((\d+)\)/#) else { return nil }
        return Int(match.1)
    }

    /// The Mac's ports in «0.0.0.0:88->88/tcp, [::]:88->88/tcp, 80/tcp», each once and in order.
    static func ports(_ text: String) -> [Int] {
        var found: Set<Int> = []
        for match in text.matches(of: #/:(\d+)(?:-(\d+))?->[\d-]+/tcp/#) {
            guard let first = Int(match.1), let last = match.2.map({ Int($0) }) ?? first, first <= last, last <= 65_535 else { continue }
            found.formUnion(first...last)
        }
        return found.sorted()
    }
}

extension String {
    fileprivate var nonEmpty: String? { isEmpty ? nil : self }
}
