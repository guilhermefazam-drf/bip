import Foundation

/// What a sprint looks like when the team talks about it: the daily's four lists. Pure, built from the snapshot.
public enum SprintDigest {
    public struct Item: Equatable, Sendable, Identifiable {
        public var key: String
        public var summary: String
        public var statusName: String
        /// Days in the current status, when that is why the task is listed.
        public var days: Double?
        public var id: String { key }

        public init(key: String, summary: String, statusName: String, days: Double? = nil) {
            self.key = key; self.summary = summary; self.statusName = statusName; self.days = days
        }
    }

    public struct Daily: Equatable, Sendable {
        /// «desde ontem», or «desde sexta-feira» after a weekend.
        public var sinceLabel: String
        public var done: [Item]
        public var inProgress: [Item]
        public var stuck: [Item]
        public var blocked: [Item]

        public init(sinceLabel: String, done: [Item], inProgress: [Item], stuck: [Item], blocked: [Item]) {
            self.sinceLabel = sinceLabel; self.done = done; self.inProgress = inProgress; self.stuck = stuck; self.blocked = blocked
        }
    }

    public struct Closing: Equatable, Sendable {
        public var planned: Double
        public var completed: Double
        /// Weight of the tasks that were not in the sprint when it started.
        public var added: Double
        /// In the sprint and not done when it closed (or now).
        public var carried: [Item]
        /// Nil when the bugs could not be read.
        public var bugsCreated: Int?
        public var bugsResolved: Int?
        /// The sprint is still open.
        public var isProvisional: Bool

        public init(
            planned: Double, completed: Double, added: Double, carried: [Item], bugsCreated: Int?, bugsResolved: Int?,
            isProvisional: Bool
        ) {
            self.planned = planned; self.completed = completed; self.added = added; self.carried = carried
            self.bugsCreated = bugsCreated; self.bugsResolved = bugsResolved; self.isProvisional = isProvisional
        }
    }

    /// The sprint's balance: a closed one as it was when closed, an open one as it is now.
    public static func closing(
        _ snapshot: SprintSnapshot, unit: MetricUnit, bugs: [BugRecord]?, now: Date, calendar: Calendar
    ) -> Closing {
        let sprint = snapshot.sprint
        let isClosed = sprint.state == "closed"
        let instant = isClosed ? (sprint.completedAt ?? sprint.end ?? now) : now
        let start = sprint.start ?? instant
        var completed = 0.0, added = 0.0
        var carried: [Item] = []
        for issue in members(snapshot, at: instant) {
            let weight = unit == .tasks ? 1 : (SprintIssueState.points(of: issue, at: instant) ?? 0)
            if !SprintIssueState.isMember(issue, sprintID: sprint.id, at: start) { added += weight }
            if snapshot.statusCategories[SprintIssueState.statusID(of: issue, at: instant)] == "done" {
                completed += weight
            } else {
                carried.append(item(issue, snapshot: snapshot, at: instant))
            }
        }
        func inside(_ date: Date) -> Bool { date >= start && date <= instant }
        return Closing(
            planned: Burndown.compute(snapshot, unit: unit, now: now, calendar: calendar).plannedScope, completed: completed,
            added: added, carried: carried, bugsCreated: bugs.map { $0.filter { inside($0.created) }.count },
            bugsResolved: bugs.map { $0.filter { $0.resolved.map(inside) ?? false }.count }, isProvisional: !isClosed)
    }

    /// Done since the previous working day began; a blocked (flagged) task appears as such; else a started one is
    /// stuck (same status for `FlowMetrics.stuckDays` or more) or in progress; one not started is left out. Holidays are not known.
    public static func daily(_ snapshot: SprintSnapshot, now: Date, calendar: Calendar) -> Daily {
        let today = calendar.startOfDay(for: now)
        var since = today
        repeat {
            since = calendar.date(byAdding: .day, value: -1, to: since) ?? since.addingTimeInterval(-86_400)
        } while !SprintIssueState.isWorkday(since, calendar)
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)
        let label = since == yesterday ? "desde ontem" : "desde sexta-feira"

        var done: [Item] = [], inProgress: [Item] = [], stuck: [Item] = [], blocked: [Item] = []
        for issue in members(snapshot, at: now) {
            let status = SprintIssueState.statusID(of: issue, at: now)
            let category = snapshot.statusCategories[status]
            if category == "done" {
                if let finished = finishedAt(issue, snapshot: snapshot, now: now), finished >= since {
                    done.append(item(issue, snapshot: snapshot, at: now))
                }
                continue
            }
            let days = max(0, now.timeIntervalSince(FlowMetrics.enteredCurrentStatus(issue, now: now))) / 86_400
            if issue.isFlagged {
                blocked.append(item(issue, snapshot: snapshot, at: now, days: days))
            } else if category == "new" {
                continue  // not started: neither in progress nor stuck
            } else if days >= FlowMetrics.stuckDays {
                stuck.append(item(issue, snapshot: snapshot, at: now, days: days))
            } else {
                inProgress.append(item(issue, snapshot: snapshot, at: now))
            }
        }
        return Daily(
            sinceLabel: label, done: done, inProgress: inProgress, stuck: stuck.sorted { ($0.days ?? 0) > ($1.days ?? 0) },
            blocked: blocked)
    }

    /// The tasks in the sprint at `instant`, in key order («A-2» before «A-10»).
    static func members(_ snapshot: SprintSnapshot, at instant: Date) -> [SprintIssue] {
        snapshot.issues.filter { SprintIssueState.isMember($0, sprintID: snapshot.sprint.id, at: instant) }
            .sorted { $0.key.localizedStandardCompare($1.key) == .orderedAscending }
    }

    static func item(_ issue: SprintIssue, snapshot: SprintSnapshot, at instant: Date, days: Double? = nil) -> Item {
        let status = SprintIssueState.statusID(of: issue, at: instant)
        return Item(
            key: issue.key, summary: issue.summary ?? "", statusName: snapshot.statusNames[status] ?? issue.status, days: days)
    }

    /// When the task last entered the done category and stayed there; nil when it never moved into it.
    static func finishedAt(_ issue: SprintIssue, snapshot: SprintSnapshot, now: Date) -> Date? {
        var finished: Date?
        for event in issue.events.filter({ $0.kind == .status && $0.date <= now }).sorted(by: { $0.date < $1.date }) {
            if snapshot.statusCategories[event.to ?? ""] != "done" {
                finished = nil
            } else if finished == nil {
                finished = event.date
            }
        }
        return finished
    }
}
