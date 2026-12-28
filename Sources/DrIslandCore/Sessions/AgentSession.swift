import Foundation

/// A Claude Code session on this Mac, as one reading found it.
public struct AgentSession: Identifiable, Equatable, Sendable {
    /// In the order the card lists them: what needs the user first.
    public enum State: Int, CaseIterable, Sendable {
        case waiting, failed, working, done
    }

    /// What a waiting session is stopped on.
    public enum Reason: Equatable, Sendable {
        case permission, input, sandbox, worker, dialog, other
    }

    /// The same for as long as the session is open. Not its `sessionId`, which changes with `/clear` and when a task is resumed.
    public let id: String
    /// The folder it runs in.
    public let project: String
    /// Only ever shown: it may say what the user is working on, so it is never stored or logged.
    public let name: String?
    public let state: State
    public let reason: Reason?
    public let startedAt: Date
    /// Nil once its process has exited.
    public let pid: Int32?
    /// What `claude attach` takes; only for the sessions in the background, which have no window.
    public let attachID: String?

    public init(
        id: String, project: String, name: String?, state: State, reason: Reason?, startedAt: Date, pid: Int32?, attachID: String?
    ) {
        self.id = id
        self.project = project
        self.name = name
        self.state = state
        self.reason = reason
        self.startedAt = startedAt
        self.pid = pid
        self.attachID = attachID
    }
}
