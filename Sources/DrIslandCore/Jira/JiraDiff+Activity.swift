import Foundation

extension JiraDiff {
    /// Jira's search can show a change a little after it was made, when a reading without it was already done.
    private static let searchIndexDelay: TimeInterval = 2 * 60

    /// The changes of a reading without the ones the user made, the others dated by when they happened.
    /// `since` is when the previous reading was made. When it cannot be told who made a change (no activity read, no
    /// name, nothing in the history that explains it), the change stays: better an alert too many than one lost.
    public static func attributed(
        _ changes: [PRChange], activity: [String: JiraActivity], me: String?, since: Date?
    ) -> [PRChange] {
        let start = since?.addingTimeInterval(-searchIndexDelay)
        return changes.compactMap { change in
            guard let cause = activity[change.ref]?.cause(of: change.kind, me: me, since: start) else { return change }
            if let me, cause.author == me { return nil }
            var dated = change
            dated.occurredAt = cause.date
            return dated
        }
    }
}

extension JiraActivity {
    fileprivate typealias Cause = (date: Date, author: String?)

    /// The event behind a change found by the diff.
    fileprivate func cause(of kind: PRChange.Kind, me: String?, since: Date?) -> Cause? {
        switch kind {
        // The diff already proved these changed, so the latest move of the field is the one, whenever it was.
        case .jiraStatus: return moves.last { $0.field == .status }.map { ($0.date, $0.author) }
        case .jiraApprovers: return moves.last { $0.field == .approvers }.map { ($0.date, $0.author) }
        case .jiraNew: return since.flatMap { arrival(me: me, since: $0) }
        case .jiraComment: return newComment(me: me, since: since)
        default: return nil
        }
    }

    /// Why a task entered the user's list: someone put it in their name, else its last move, else it was created.
    /// Only since the previous reading: the user may have taken it weeks ago and someone reopened it now.
    private func arrival(me: String?, since: Date) -> Cause? {
        let recent = moves.filter { $0.date >= since }
        let given = recent.last { move in
            guard let me, move.field != .status else { return false }
            return move.to.contains(me) && !move.from.contains(me)
        }
        if let move = given ?? recent.last { return (move.date, move.author) }
        return created.flatMap { $0 >= since ? ($0, creator) : nil }
    }

    /// The latest comment by someone else, unless the only new ones are the user's (a long thread comes cut in the
    /// search, so counting authors there can take the user's comment for someone else's).
    private func newComment(me: String?, since: Date?) -> Cause? {
        let others = comments.last { me == nil || $0.author != me }
        if let since, let mine = comments.last(where: { me != nil && $0.author == me }), mine.date >= since,
            (others?.date ?? .distantPast) < since
        {
            return (mine.date, mine.author)
        }
        return others.map { ($0.date, $0.author) }
    }
}
