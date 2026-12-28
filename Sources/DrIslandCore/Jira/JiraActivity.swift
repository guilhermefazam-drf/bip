import Foundation

/// Who changed a task and when, read only for the tasks a reading found changed: enough to leave the user's own actions
/// out of the alerts and to date everyone else's.
public struct JiraActivity: Equatable, Sendable {
    public enum Field: Equatable, Sendable { case status, assignee, approvers }

    /// One change of a field. Names are display names, as everywhere else in the app.
    public struct Move: Equatable, Sendable {
        public let field: Field
        public let date: Date
        public let author: String?
        public let from: [String]
        public let to: [String]

        public init(field: Field, date: Date, author: String?, from: [String] = [], to: [String] = []) {
            self.field = field; self.date = date; self.author = author; self.from = from; self.to = to
        }
    }

    public struct Comment: Equatable, Sendable {
        public let date: Date
        public let author: String?
        public init(date: Date, author: String?) { self.date = date; self.author = author }
    }

    /// Oldest first.
    public var moves: [Move]
    /// The latest comments, oldest first.
    public var comments: [Comment]
    public var created: Date?
    public var creator: String?

    public init(moves: [Move] = [], comments: [Comment] = [], created: Date? = nil, creator: String? = nil) {
        self.moves = moves.sorted { $0.date < $1.date }
        self.comments = comments.sorted { $0.date < $1.date }
        self.created = created; self.creator = creator
    }
}
