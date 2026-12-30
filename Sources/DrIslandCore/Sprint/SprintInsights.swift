import Foundation

/// The numbers a team lead asks about a sprint beyond its burndown. Pure, built from snapshots.
public enum SprintInsights {
    /// From this many points a task is too big to follow.
    public static let bigTaskPoints = 8.0
    /// An earlier closed sprint count from which a task keeps coming back.
    public static let repeatingAfter = 2

    /// The tasks the team marked as the sprint's goal, by where they are.
    public struct Goal: Equatable, Sendable {
        public var done: [SprintDigest.Item]
        public var inProgress: [SprintDigest.Item]
        public var notStarted: [SprintDigest.Item]
        public var blocked: [SprintDigest.Item]
        public var total: Int { done.count + inProgress.count + notStarted.count + blocked.count }
    }

    /// What entered after the sprint started (tasks removed from it are not read).
    public struct Scope: Equatable, Sendable {
        public var planned: Double
        public var added: Double
        public var items: [SprintDigest.Item]
    }

    /// Median days a task stayed in one in-progress status.
    public struct Wait: Equatable, Sendable, Identifiable {
        public var name: String
        public var days: Double
        public var id: String { name }
    }

    /// Median days from starting a task to finishing it, in one sprint.
    public struct Cycle: Equatable, Sendable, Identifiable {
        public var id: Int
        public var name: String
        public var days: Double
    }

    public struct Repeater: Equatable, Sendable, Identifiable {
        public var item: SprintDigest.Item
        public var sprints: Int
        public var id: String { item.key }
    }

    public struct Hygiene: Equatable, Sendable {
        public var unestimated: [SprintDigest.Item]
        public var big: [SprintDigest.Item]
        public var longBlocked: [SprintDigest.Item]
        public var isClean: Bool { unestimated.isEmpty && big.isEmpty && longBlocked.isEmpty }
    }

    public static func goal(_ snapshot: SprintSnapshot, now: Date) -> Goal {
        let instant = instant(snapshot, now: now)
        var goal = Goal(done: [], inProgress: [], notStarted: [], blocked: [])
        for issue in SprintDigest.members(snapshot, at: instant) where JiraTask.marksSprintGoal(issue.labels ?? []) {
            let item = SprintDigest.item(issue, snapshot: snapshot, at: instant)
            switch category(of: issue, snapshot: snapshot, at: instant) {
            case "done": goal.done.append(item)
            case _ where issue.isFlagged: goal.blocked.append(item)
            case "new": goal.notStarted.append(item)
            default: goal.inProgress.append(item)
            }
        }
        return goal
    }

    public static func scope(_ snapshot: SprintSnapshot, unit: MetricUnit, now: Date) -> Scope {
        let instant = instant(snapshot, now: now)
        let start = snapshot.sprint.start ?? instant
        var scope = Scope(planned: 0, added: 0, items: [])
        for issue in snapshot.issues where SprintIssueState.isMember(issue, sprintID: snapshot.sprint.id, at: start) {
            scope.planned += weight(issue, unit: unit, at: start)
        }
        for issue in SprintDigest.members(snapshot, at: instant)
        where !SprintIssueState.isMember(issue, sprintID: snapshot.sprint.id, at: start) {
            scope.added += weight(issue, unit: unit, at: instant)
            scope.items.append(SprintDigest.item(issue, snapshot: snapshot, at: instant))
        }
        return scope
    }

    /// The longest first.
    public static func waits(_ snapshot: SprintSnapshot, now: Date) -> [Wait] {
        var stays: [String: [Double]] = [:]
        for issue in SprintDigest.members(snapshot, at: instant(snapshot, now: now)) {
            for stay in FlowMetrics.finishedStays(of: issue) where snapshot.statusCategories[stay.status] == "indeterminate" {
                stays[snapshot.statusNames[stay.status] ?? stay.status, default: []].append(stay.days)
            }
        }
        return stays.compactMap { name, days in FlowMetrics.median(days).map { Wait(name: name, days: $0) } }
            .sorted { $0.days != $1.days ? $0.days > $1.days : $0.name < $1.name }
    }

    /// Oldest sprint first; a sprint where nothing that was started got finished is left out.
    public static func cycles(_ snapshots: [SprintSnapshot], now: Date) -> [Cycle] {
        snapshots.sorted { ($0.sprint.start ?? .distantPast) < ($1.sprint.start ?? .distantPast) }.compactMap { snapshot in
            let instant = instant(snapshot, now: now)
            let start = snapshot.sprint.start ?? .distantPast
            let days = SprintDigest.members(snapshot, at: instant).compactMap { issue -> Double? in
                guard let finished = SprintDigest.finishedAt(issue, snapshot: snapshot, now: instant), finished >= start,
                    let began = issue.events.filter({
                        $0.kind == .status && snapshot.statusCategories[$0.to ?? ""] == "indeterminate"
                    }).map(\.date).min(), began <= finished
                else { return nil }
                return finished.timeIntervalSince(began) / 86_400
            }
            return FlowMetrics.median(days).map { Cycle(id: snapshot.sprint.id, name: snapshot.sprint.name, days: $0) }
        }
    }

    /// Open tasks that already went through `repeatingAfter` or more closed sprints, the most travelled first.
    public static func repeaters(_ snapshot: SprintSnapshot, closedSprints: Set<Int>, now: Date) -> [Repeater] {
        let instant = instant(snapshot, now: now)
        let others = Set(closedSprints.subtracting([snapshot.sprint.id]).map(String.init))
        return SprintDigest.members(snapshot, at: instant).compactMap { issue -> Repeater? in
            guard category(of: issue, snapshot: snapshot, at: instant) != "done" else { return nil }
            var seen = Set<String>()
            for event in issue.events where event.kind == .sprint && event.date <= instant {
                seen.formUnion(SprintIssueState.sprintIDs(event.from))
                seen.formUnion(SprintIssueState.sprintIDs(event.to))
            }
            let count = seen.intersection(others).count
            guard count >= repeatingAfter else { return nil }
            return Repeater(item: SprintDigest.item(issue, snapshot: snapshot, at: instant), sprints: count)
        }.sorted { $0.sprints > $1.sprints }
    }

    /// Open tasks that need tidying: no points, too many points, or flagged for days.
    public static func hygiene(_ snapshot: SprintSnapshot, now: Date) -> Hygiene {
        let instant = instant(snapshot, now: now)
        var result = Hygiene(unestimated: [], big: [], longBlocked: [])
        for issue in SprintDigest.members(snapshot, at: instant)
        where category(of: issue, snapshot: snapshot, at: instant) != "done" {
            let item = SprintDigest.item(issue, snapshot: snapshot, at: instant)
            let points = SprintIssueState.points(of: issue, at: instant) ?? 0
            if points == 0 { result.unestimated.append(item) }
            if points >= bigTaskPoints { result.big.append(item) }
            let days = instant.timeIntervalSince(FlowMetrics.enteredCurrentStatus(issue, now: instant)) / 86_400
            if issue.isFlagged, days >= FlowMetrics.stuckDays { result.longBlocked.append(item) }
        }
        return result
    }

    /// A closed sprint is looked at as it was when closed.
    private static func instant(_ snapshot: SprintSnapshot, now: Date) -> Date {
        snapshot.sprint.state == "closed" ? (snapshot.sprint.completedAt ?? snapshot.sprint.end ?? now) : now
    }

    private static func category(of issue: SprintIssue, snapshot: SprintSnapshot, at instant: Date) -> String? {
        snapshot.statusCategories[SprintIssueState.statusID(of: issue, at: instant)]
    }

    private static func weight(_ issue: SprintIssue, unit: MetricUnit, at instant: Date) -> Double {
        unit == .tasks ? 1 : (SprintIssueState.points(of: issue, at: instant) ?? 0)
    }
}
