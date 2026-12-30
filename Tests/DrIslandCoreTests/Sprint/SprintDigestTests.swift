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
        #expect(result.inProgress.map(\.key) == ["A-3"])
        #expect(result.done.isEmpty)
        #expect(Int(result.stuck[0].days ?? 0) == 6)
    }
}
