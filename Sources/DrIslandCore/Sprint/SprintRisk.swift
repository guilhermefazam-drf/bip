import Foundation

/// What puts an active sprint at risk and has not been said yet. Pure: the caller keeps the keys already announced.
public enum SprintRisk {
    public struct Check: Equatable, Sendable {
        /// At most one per kind of risk.
        public var changes: [PRChange]
        /// The keys given, plus those of what is in `changes`.
        public var announced: Set<String>
    }

    /// Complete working days after the first one before the forecast says anything: at the start it rarely closes.
    static let forecastAfterWorkdays = 2
    private static let listedKeys = 3

    public static func check(
        _ snapshot: SprintSnapshot, announced: Set<String>, now: Date, calendar: Calendar, locale: Locale = .current
    ) -> Check {
        let sprint = snapshot.sprint
        var result = Check(changes: [], announced: announced)
        func alert(_ type: String, _ text: String) {
            result.changes.append(PRChange(prID: "sprint:\(sprint.id):\(type)", ref: sprint.name, title: text, kind: .sprintRisk))
        }

        if let forecast = forecast(snapshot, now: now, calendar: calendar), !announced.contains("\(sprint.id):forecast") {
            let amount = SprintNumber.format(forecast.left.rounded(), locale: locale)
            alert("forecast", "ao ritmo atual sobram ~\(amount) \(forecast.unit == .points ? "pts" : "tasks")")
            result.announced.insert("\(sprint.id):forecast")
        }

        // One alert for the tasks of a kind not announced before.
        func tasks(_ type: String, _ found: [(key: String, mark: String)], _ text: (Int) -> String) {
            let new = found.filter { !announced.contains("\(sprint.id):\(type):\($0.mark)") }
            guard !new.isEmpty else { return }
            let names = new.prefix(listedKeys).map(\.key).joined(separator: ", ") + (new.count > listedKeys ? "…" : "")
            alert(type, "\(text(new.count)): \(names)")
            for task in new { result.announced.insert("\(sprint.id):\(type):\(task.mark)") }
        }

        let members = SprintDigest.members(snapshot, at: now)
        if let start = sprint.start {
            let added = members.filter { !SprintIssueState.isMember($0, sprintID: sprint.id, at: start) }
            tasks("scope", added.map { ($0.key, $0.key) }) {
                "\($0 == 1 ? "entrou 1 task" : "entraram \($0) tasks") depois do início"
            }
        }
        let open = members.filter { snapshot.statusCategories[SprintIssueState.statusID(of: $0, at: now)] != "done" }
        tasks("flag", open.filter(\.isFlagged).map { ($0.key, $0.key) }) {
            $0 == 1 ? "1 task bloqueada" : "\($0) tasks bloqueadas"
        }
        let stuck = open.filter {
            !$0.isFlagged && snapshot.statusCategories[SprintIssueState.statusID(of: $0, at: now)] != "new"
                && now.timeIntervalSince(FlowMetrics.enteredCurrentStatus($0, now: now)) >= FlowMetrics.stuckDays * 86_400
        }
        // The mark carries the status: stuck again further on is news.
        tasks("stuck", stuck.map { ($0.key, "\($0.key):\(SprintIssueState.statusID(of: $0, at: now))") }) {
            "\($0 == 1 ? "1 task parada" : "\($0) tasks paradas") há \(Int(FlowMetrics.stuckDays)) dias ou mais"
        }
        return result
    }

    /// Drops the keys of sprints that are no longer active.
    public static func prune(_ announced: Set<String>, active: Set<Int>) -> Set<String> {
        announced.filter { key in key.split(separator: ":").first.flatMap { Int($0) }.map(active.contains) ?? false }
    }

    /// What will be left at the end at the pace so far, in points, or in tasks for a sprint without points.
    private static func forecast(_ snapshot: SprintSnapshot, now: Date, calendar: Calendar) -> (left: Double, unit: MetricUnit)? {
        let sprint = snapshot.sprint
        // As of the end of yesterday: in the morning nothing is done yet, and counting today would understate the pace.
        let asOf = calendar.startOfDay(for: now).addingTimeInterval(-1)
        guard let start = sprint.start, let firstFullDay = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: start)),
            let yesterday = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: now)),
            SprintPace.workdays(from: firstFullDay, through: yesterday, calendar) >= forecastAfterWorkdays
        else { return nil }
        for unit in [MetricUnit.points, .tasks] {
            let burndown = Burndown.compute(snapshot, unit: unit, now: asOf, calendar: calendar)
            guard
                let pace = SprintPace.compute(
                    burndown, start: sprint.start, end: sprint.end, closed: sprint.state == "closed", now: asOf, calendar: calendar),
                pace.scope > 0
            else { continue }
            guard let left = pace.forecastLeft, left >= 0.5 else { return nil }
            return (left, unit)
        }
        return nil
    }
}
