/// What an action applies to: one container, or every service of a Compose project.
public enum ContainerTarget: Hashable, Sendable {
    case container(id: String)
    case project(String)
}
