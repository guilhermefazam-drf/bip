/// What the app does about the setup assistant when it starts.
public enum LaunchPlan: Equatable, Sendable {
    /// A new installation: keep everything on this Mac until the person chooses, and show the assistant.
    case firstRun
    /// The assistant was left unfinished (the app quit while it was open).
    case resume
    /// An installation from before the assistant: mark it done and change nothing.
    case markDone
    case nothing

    /// Keys macOS writes into an app's preferences on its own, and the flag of the old app's migration.
    private static let foreignPrefixes = ["NS", "Apple", "com.apple", "AK", "PK", "_", "WebKit"]
    private static let ignored: Set<String> = ["migratedFromTokenIsland"]

    /// - Parameter persisted: the keys the app's preferences already hold, before anything registers or writes.
    public static func of(persisted: some Sequence<String>, done: Bool, pending: Bool) -> LaunchPlan {
        if done { return .nothing }
        if pending { return .resume }
        let used = persisted.contains { key in
            !ignored.contains(key) && !foreignPrefixes.contains { key.hasPrefix($0) }
        }
        return used ? .markDone : .firstRun
    }
}
