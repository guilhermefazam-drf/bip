import Foundation
import Testing

@testable import DrIslandCore

@Suite struct SprintDigestTests {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }
    private func date(_ iso: String) -> Date { SprintParser.parseDate(iso)! }
    /// A Monday.
    private var monday: Date { date("2026-10-19T09:30:00.000Z") }
    private let categories = ["1": "new", "2": "indeterminate", "3": "done"]

    private func issue(
        _ key: String, status: String, flagged: Bool = false, moves: [(String, String, String)] = []
    ) -> SprintIssue {
        SprintIssue(
            key: key, type: "Story", points: 2, status: ["1": "Por fazer", "2": "Em curso", "3": "Concluído"][status] ?? status,
            statusID: status, isFlagged: flagged, created: date("2026-10-01T09:00:00.000Z"), resolved: nil,
            events: moves.map { SprintIssueEvent(date: date($0.0), kind: .status, from: $0.1, to: $0.2) }, summary: "Título \(key)")
    }

    private func daily(_ issues: [SprintIssue], now: Date? = nil) -> SprintDigest.Daily {
        let sprint = SprintRecord(
            id: 1, name: "S", boardID: 1, start: date("2026-10-12T09:00:00.000Z"), end: date("2026-10-23T09:00:00.000Z"),
            state: "active", completedAt: nil)
        let snapshot = SprintSnapshot(
            sprint: sprint, issues: issues, statusCategories: categories, fetchedAt: monday,
            statusNames: ["1": "Por fazer", "2": "Em curso", "3": "Concluído"])
        return SprintDigest.daily(snapshot, now: now ?? monday, calendar: calendar)
    }

    @Test func onMondayDoneReachesBackToFriday() {
        let friday = issue("A-1", status: "3", moves: [("2026-10-16T08:00:00.000Z", "2", "3")])
        let thursday = issue("A-2", status: "3", moves: [("2026-10-15T18:00:00.000Z", "2", "3")])
        let result = daily([friday, thursday])
        #expect(result.done.map(\.key) == ["A-1"])
        #expect(result.done.first?.summary == "Título A-1")
        #expect(result.sinceLabel == "desde sexta-feira")
        #expect(daily([], now: date("2026-10-20T09:00:00.000Z")).sinceLabel == "desde ontem")
    }

    @Test func aReopenedTaskIsNotDone() {
        let reopened = issue(
            "A-1", status: "2", moves: [("2026-10-16T08:00:00.000Z", "2", "3"), ("2026-10-19T08:00:00.000Z", "3", "2")])
        #expect(daily([reopened]).done.isEmpty)
    }

    @Test func eachOpenTaskAppearsOnceBlockedBeforeStuckBeforeInProgress() {
        let blocked = issue("A-1", status: "2", flagged: true, moves: [("2026-10-13T09:00:00.000Z", "1", "2")])
        let stuck = issue("A-2", status: "2", moves: [("2026-10-13T09:00:00.000Z", "1", "2")])
        let moving = issue("A-3", status: "2", moves: [("2026-10-18T09:00:00.000Z", "1", "2")])
        let waiting = issue("A-4", status: "1", moves: [("2026-10-18T09:00:00.000Z", "2", "1")])
        let result = daily([blocked, stuck, moving, waiting])
        #expect(result.blocked.map(\.key) == ["A-1"])
        #expect(result.stuck.map(\.key) == ["A-2"])
        // Not started, however long ago, is neither stuck nor in progress.
        #expect(daily([issue("A-5", status: "1")]).stuck.isEmpty)
        #expect(result.inProgress.map(\.key) == ["A-3"])
        #expect(result.done.isEmpty)
        #expect(Int(result.stuck[0].days ?? 0) == 6)
    }

    private func closing(state: String, bugs: [BugRecord]?) -> SprintDigest.Closing {
        let sprint = SprintRecord(
            id: 1, name: "S", boardID: 1, start: date("2026-10-12T09:00:00.000Z"), end: date("2026-10-23T09:00:00.000Z"),
            state: state, completedAt: state == "closed" ? date("2026-10-23T17:00:00.000Z") : nil)
        let done = issue("A-1", status: "3", moves: [("2026-10-14T08:00:00.000Z", "2", "3")])
        let open = issue("A-2", status: "2")
        // Joined two days after the start.
        var added = issue("A-3", status: "1")
        added.events = [SprintIssueEvent(date: date("2026-10-14T09:00:00.000Z"), kind: .sprint, from: "", to: "1")]
        // Finished after the sprint was closed: still carried over.
        let late = issue("A-4", status: "3", moves: [("2026-10-26T08:00:00.000Z", "2", "3")])
        let snapshot = SprintSnapshot(
            sprint: sprint, issues: [done, open, added, late], statusCategories: categories, fetchedAt: monday,
            statusNames: ["1": "Por fazer", "2": "Em curso", "3": "Concluído"])
        return SprintDigest.closing(
            snapshot, unit: .points, bugs: bugs,
            now: date(state == "closed" ? "2026-10-30T12:00:00.000Z" : "2026-10-20T12:00:00.000Z"), calendar: calendar)
    }

    @Test func aClosedSprintIsTakenAsItWasClosed() {
        let result = closing(state: "closed", bugs: nil)
        #expect(!result.isProvisional)
        #expect(result.planned == 6)
        #expect(result.completed == 2)
        #expect(result.added == 2)
        #expect(result.carried.map(\.key) == ["A-2", "A-3", "A-4"])
        #expect(result.bugsCreated == nil && result.bugsResolved == nil)
    }

    @Test func anOpenSprintIsProvisionalAndCountsBugsInsideIt() {
        let bugs = [
            BugRecord(key: "B-1", created: date("2026-10-13T00:00:00.000Z"), resolved: date("2026-10-15T00:00:00.000Z")),
            BugRecord(key: "B-2", created: date("2026-10-01T00:00:00.000Z"), resolved: date("2026-10-16T00:00:00.000Z")),
            BugRecord(key: "B-3", created: date("2026-10-19T00:00:00.000Z"), resolved: nil),
            BugRecord(key: "B-4", created: date("2026-10-01T00:00:00.000Z"), resolved: date("2026-10-02T00:00:00.000Z")),
        ]
        let result = closing(state: "active", bugs: bugs)
        #expect(result.isProvisional)
        #expect(result.bugsCreated == 2)
        #expect(result.bugsResolved == 2)
    }
}
