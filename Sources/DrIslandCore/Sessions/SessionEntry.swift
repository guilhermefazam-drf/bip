import Foundation

/// A row of the card: a session and since when it is in its state.
public struct SessionEntry: Identifiable, Equatable, Sendable {
    public let session: AgentSession
    /// Nil when it was already like that in the first reading: Claude Code does not say when it changed.
    public let since: Date?

    public var id: String { session.id }

    public init(session: AgentSession, since: Date?) {
        self.session = session
        self.since = since
    }
}
