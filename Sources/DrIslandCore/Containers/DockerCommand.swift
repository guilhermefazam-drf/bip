/// Every `docker` command this app can run. The list is closed: `ContainersClient` takes nothing else, so there is no
/// way to remove, kill, prune, run or enter a container from here. The names come from Docker's own answers and are
/// checked again, so none can be read as an option.
public enum DockerCommand: Equatable, Sendable {
    case list
    case run(ContainerAction, ContainerTarget)

    /// Throws `ContainersError.refused` for an id or a project name that Docker could not have given.
    public func arguments() throws -> [String] {
        switch self {
        case .list:
            return ["ps", "--all", "--format", ContainerParser.format]
        case .run(let action, .container(let id)):
            guard !id.isEmpty, id.allSatisfy({ $0.isASCII && $0.isHexDigit && !$0.isUppercase }) else { throw ContainersError.refused(id) }
            return [action.rawValue, id]
        case .run(let action, .project(let name)):
            // Compose finds the project by its containers' labels (no file needed) and follows the services' order.
            guard Self.isProjectName(name) else { throw ContainersError.refused(name) }
            return ["compose", "--project-name", name, action.rawValue]
        }
    }

    /// Compose's own rule: lowercase letters, digits, dashes and underscores, starting with a letter or a digit.
    private static func isProjectName(_ name: String) -> Bool {
        func isPlain(_ c: Character) -> Bool { ("a"..."z").contains(c) || ("0"..."9").contains(c) }
        guard let first = name.first, isPlain(first) else { return false }
        return name.allSatisfy { isPlain($0) || $0 == "-" || $0 == "_" }
    }
}
