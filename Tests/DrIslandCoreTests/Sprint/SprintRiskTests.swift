import Foundation
import Testing

@testable import DrIslandCore

@Suite struct SprintRiskTests {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }
    private func date(_ iso: String) -> Date { SprintParser.parseDate(iso)! }
    /// Thursday of the first week: Tuesday and Wednesday are complete.
    private var thursday: Date { date("2026-10-15T09:30:00.000Z") }

    private func issue(
        _ key: String, status: String = "2", flagged: Bool = false, since: String = "2026-10-14T09:00:00.000Z",
        joined: String? = nil
    ) -> SprintIssue {
        var events = [SprintIssueEvent(date: date(since), kind: .status, from: "1", to: status)]
        if let joined { events.append(SprintIssueEvent(date: date(joined), kind: .sprint, from: "", to: "5")) }
        return SprintIssue(
            key: key, type: "Story", points: 3, status: status, statusID: status, isFlagged: flagged,
            created: date("2026-10-01T09:00:00.000Z"), resolved: nil, events: events)
    }

    private func snapshot(_ issues: [SprintIssue]) -> SprintSnapshot {
        SprintSnapshot(
            sprint: SprintRecord(
                id: 5, name: "Sprint 5", boardID: 1, start: date("2026-10-12T09:00:00.000Z"), end: date("2026-10-23T18:00:00.000Z"),
                state: "active", completedAt: nil),
            issues: issues, statusCategories: ["1": "new", "2": "indeterminate", "3": "done"], fetchedAt: thursday)
    }

    private func check(_ issues: [SprintIssue], announced: Set<String> = [], now: Date? = nil) -> SprintRisk.Check {
        SprintRisk.check(
            snapshot(issues), announced: announced, now: now ?? thursday, calendar: calendar, locale: Locale(identifier: "pt_PT"))
    }

    @Test func aForecastThatDoesNotCloseWaitsForTwoWorkingDays() {
        let open = [issue("A-1"), issue("A-2")]
        #expect(check(open, now: date("2026-10-14T09:30:00.000Z")).changes.isEmpty)
        let result = check(open)
        #expect(result.changes.map(\.prID) == ["sprint:5:forecast"])
        #expect(result.changes.first?.message == "SPRINT - Sprint 5: ao ritmo atual sobram ~6 pts")
        #expect(result.announced == ["5:forecast"])
        #expect(check(open, announced: result.announced).changes.isEmpty)
        #expect(check([issue("A-1", status: "3")]).changes.isEmpty)
    }

    @Test func aSprintOnPaceSaysNothingInTheMorningBeforeTodaysWork() {
        // Ten tasks in ten working days, one finished on each of the three days gone by.
        let done = ["12", "13", "14"].enumerated().map {
            issue("A-\($0.offset)", status: "3", since: "2026-10-\($0.element)T15:00:00.000Z")
        }
        let open = (3...9).map { issue("A-\($0)", status: "1", since: "2026-10-14T15:00:00.000Z") }
        #expect(check(done + open).changes.isEmpty)
    }

    @Test func newScopeFlaggedAndStuckTasksEachAlertOnce() {
        let issues = [
            issue("A-1", status: "3"), issue("A-2", status: "3", joined: "2026-10-14T10:00:00.000Z"),
            issue("A-3", status: "3", flagged: true),
            issue("A-4", flagged: true), issue("A-5", since: "2026-10-09T09:00:00.000Z"),
            issue("A-6", status: "1", since: "2026-10-09T09:00:00.000Z"),
        ]
        let result = check(issues, announced: ["5:forecast"])
        #expect(
            result.changes.map(\.message) == [
                "SPRINT - Sprint 5: entrou 1 task depois do início: A-2",
                "SPRINT - Sprint 5: 1 task bloqueada: A-4",
                "SPRINT - Sprint 5: 1 task parada há 3 dias ou mais: A-5",
            ])
        #expect(result.announced.isSuperset(of: ["5:scope:A-2", "5:flag:A-4", "5:stuck:A-5:2"]))
        #expect(check(issues, announced: result.announced).changes.isEmpty)
    }

    @Test func onlyWhatIsNewIsCountedAndALongListIsCut() {
        let flagged = (1...5).map { issue("A-\($0)", flagged: true) }
        let result = check(flagged, announced: ["5:forecast", "5:flag:A-1"])
        #expect(result.changes.map(\.message) == ["SPRINT - Sprint 5: 4 tasks bloqueadas: A-2, A-3, A-4…"])
    }

    @Test func theKeysOfSprintsNoLongerActiveAreForgotten() {
        #expect(SprintRisk.prune(["5:forecast", "4:flag:A-1", "lixo"], active: [5]) == ["5:forecast"])
    }
}
