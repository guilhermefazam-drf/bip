import Foundation
import Testing

@testable import DrIslandCore

@Suite struct SprintInsightsTests {
    private func date(_ iso: String) -> Date { SprintParser.parseDate(iso)! }
    private var now: Date { date("2026-10-20T09:00:00.000Z") }

    private func issue(
        _ key: String, status: String = "2", points: Double? = 3, flagged: Bool = false, labels: [String] = [],
        created: String = "2026-10-01T09:00:00.000Z", events: [SprintIssueEvent] = []
    ) -> SprintIssue {
        SprintIssue(
            key: key, type: "Story", points: points, status: status, statusID: status, isFlagged: flagged, created: date(created),
            resolved: nil, events: events, summary: "T \(key)", labels: labels)
    }
    private func move(_ day: String, _ from: String, _ to: String, kind: SprintIssueEvent.Kind = .status) -> SprintIssueEvent {
        SprintIssueEvent(date: date("2026-10-\(day)T09:00:00.000Z"), kind: kind, from: from, to: to)
    }
    private func snapshot(_ issues: [SprintIssue]) -> SprintSnapshot {
        SprintSnapshot(
            sprint: SprintRecord(
                id: 5, name: "S5", boardID: 1, start: date("2026-10-12T09:00:00.000Z"), end: date("2026-10-23T09:00:00.000Z"),
                state: "active", completedAt: nil),
            issues: issues, statusCategories: ["1": "new", "2": "indeterminate", "3": "done", "4": "indeterminate"], fetchedAt: now,
            statusNames: ["2": "Em curso", "4": "Em review"])
    }

    @Test func theGoalSplitsByState() {
        let goal = SprintInsights.goal(
            snapshot([
                issue("A-1", status: "3", labels: ["Sprint_Goal"]), issue("A-2", labels: ["sprint-goal"]),
                issue("A-3", status: "1", labels: ["sprintgoal"]), issue("A-4", flagged: true, labels: ["Sprint Goal"]), issue("A-5"),
            ]), now: now)
        #expect(goal.done.map(\.key) == ["A-1"])
        #expect(goal.inProgress.map(\.key) == ["A-2"])
        #expect(goal.notStarted.map(\.key) == ["A-3"])
        #expect(goal.blocked.map(\.key) == ["A-4"])
        #expect(goal.total == 4)
    }

    @Test func whatEnteredAfterTheStartIsNewScope() {
        let scope = SprintInsights.scope(
            snapshot([issue("A-1"), issue("A-2", points: 5, events: [move("14", "", "5", kind: .sprint)])]), unit: .points, now: now)
        #expect(scope.planned == 3)
        #expect(scope.added == 5)
        #expect(scope.items.map(\.key) == ["A-2"])
    }

    @Test func waitsAreTheMedianStayPerInProgressStatus() {
        let waits = SprintInsights.waits(
            snapshot([issue("A-1", status: "3", events: [move("12", "1", "2"), move("14", "2", "4"), move("19", "4", "3")])]),
            now: now)
        #expect(waits.map(\.name) == ["Em review", "Em curso"])
        #expect(waits.map(\.days) == [5, 2])
    }

    @Test func cycleTimeRunsFromStartingToFinishing() {
        let cycles = SprintInsights.cycles(
            [snapshot([issue("A-1", status: "3", events: [move("13", "1", "2"), move("17", "2", "3")])])], now: now)
        #expect(cycles.map(\.days) == [4])
    }

    @Test func aTaskFromTwoClosedSprintsRepeats() {
        let twice = issue("A-1", events: [move("01", "3", "3, 4", kind: .sprint), move("12", "3, 4", "3, 4, 5", kind: .sprint)])
        let once = issue("A-2", events: [move("12", "4", "4, 5", kind: .sprint)])
        let repeaters = SprintInsights.repeaters(snapshot([twice, once]), closedSprints: [3, 4], now: now)
        #expect(repeaters.map(\.id) == ["A-1"])
        #expect(repeaters.first?.sprints == 2)
    }

    @Test func hygieneListsOpenTasksOnly() {
        let hygiene = SprintInsights.hygiene(
            snapshot([
                issue("A-1", points: nil), issue("A-2", points: 8), issue("A-3", flagged: true),
                issue("A-4", status: "3", points: nil),
            ]), now: now)
        #expect(hygiene.unestimated.map(\.key) == ["A-1"])
        #expect(hygiene.big.map(\.key) == ["A-2"])
        #expect(hygiene.longBlocked.map(\.key) == ["A-3"])
    }
}

@Suite struct SprintInsightHeadlineTests {
    private let item = SprintDigest.Item(key: "A-1", summary: "T", statusName: "Em curso", days: 1)

    @Test func entriesWithoutPointsAreCountedNotSummed() {
        let headline = SprintHeadline.scope(SprintInsights.Scope(planned: 10, added: 0, items: [item]), unit: .points)
        #expect(headline.title == "1 task entrou")
    }

    @Test func aRisingCycleTimeWarns() {
        let cycles = [
            SprintInsights.Cycle(id: 1, name: "S1", days: 2), SprintInsights.Cycle(id: 2, name: "S2", days: 4),
        ]
        #expect(SprintHeadline.cycles(cycles)?.tone == .warning)
        #expect(SprintHeadline.cycles([]) == nil)
    }

    @Test func oldBugsAreCriticalPastThirtyDays() {
        #expect(SprintHeadline.bugAging(over14: 3, over30: 1).tone == .critical)
        #expect(SprintHeadline.bugAging(over14: 0, over30: 0).tone == .good)
    }
}
